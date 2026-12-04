
`timescale 1ns/1ps

module tb_axi4_lite_slave;

    // Configuration
    localparam int ADDR_WIDTH = 32;
    localparam int DATA_WIDTH = 32;
    localparam int NUM_REGS   = 16;

    localparam logic [1:0] RESP_OKAY   = 2'b00;
    localparam logic [1:0] RESP_SLVERR = 2'b10;

    // Clock and reset
    logic ACLK;
    logic ARESETn;

    // AXI write address channel
    logic [ADDR_WIDTH-1:0] S_AXI_AWADDR;
    logic S_AXI_AWVALID;
    logic S_AXI_AWREADY;

    // AXI write data channel
    logic [DATA_WIDTH-1:0] S_AXI_WDATA;
    logic [(DATA_WIDTH/8)-1:0] S_AXI_WSTRB;
    logic S_AXI_WVALID;
    logic S_AXI_WREADY;

    // AXI write response channel
    logic [1:0] S_AXI_BRESP;
    logic S_AXI_BVALID;
    logic S_AXI_BREADY;

    // AXI read address channel
    logic [ADDR_WIDTH-1:0] S_AXI_ARADDR;
    logic S_AXI_ARVALID;
    logic S_AXI_ARREADY;

    // AXI read data channel
    logic [DATA_WIDTH-1:0] S_AXI_RDATA;
    logic [1:0] S_AXI_RRESP;
    logic S_AXI_RVALID;
    logic S_AXI_RREADY;

    logic [DATA_WIDTH-1:0] read_data;
    logic [1:0] read_resp;
    logic [1:0] write_resp;

    integer test_count;


    // DUT
    axi4_lite_slave #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .NUM_REGS   (NUM_REGS)
    ) dut (
        .ACLK          (ACLK),
        .ARESETn       (ARESETn),

        .S_AXI_AWADDR  (S_AXI_AWADDR),
        .S_AXI_AWVALID (S_AXI_AWVALID),
        .S_AXI_AWREADY (S_AXI_AWREADY),

        .S_AXI_WDATA   (S_AXI_WDATA),
        .S_AXI_WSTRB   (S_AXI_WSTRB),
        .S_AXI_WVALID  (S_AXI_WVALID),
        .S_AXI_WREADY  (S_AXI_WREADY),

        .S_AXI_BRESP   (S_AXI_BRESP),
        .S_AXI_BVALID  (S_AXI_BVALID),
        .S_AXI_BREADY  (S_AXI_BREADY),

        .S_AXI_ARADDR  (S_AXI_ARADDR),
        .S_AXI_ARVALID (S_AXI_ARVALID),
        .S_AXI_ARREADY (S_AXI_ARREADY),

        .S_AXI_RDATA   (S_AXI_RDATA),
        .S_AXI_RRESP   (S_AXI_RRESP),
        .S_AXI_RVALID  (S_AXI_RVALID),
        .S_AXI_RREADY  (S_AXI_RREADY)
    );


    // Clock generation: 10 ns period
    initial ACLK = 1'b0;
    always #5 ACLK = ~ACLK;


    // ---------------------------------------------------------
    // Send write address and wait for AW handshake
    // ---------------------------------------------------------
    task automatic send_aw(input logic [ADDR_WIDTH-1:0] addr);
        begin
            @(negedge ACLK);
            S_AXI_AWADDR  = addr;
            S_AXI_AWVALID = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_AWREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;
        end
    endtask


    // ---------------------------------------------------------
    // Send write data and wait for W handshake
    // ---------------------------------------------------------
    task automatic send_w(
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strb
    );
        begin
            @(negedge ACLK);
            S_AXI_WDATA  = data;
            S_AXI_WSTRB  = strb;
            S_AXI_WVALID = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_WREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_WVALID = 1'b0;
        end
    endtask


    // ---------------------------------------------------------
    // Complete a write transaction.
    // aw_first = 1: AW arrives before W
    // aw_first = 0: W arrives before AW
    // stall_cycles: number of cycles to hold BREADY low
    // ---------------------------------------------------------
    task automatic write_transaction(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strb,
        input logic aw_first,
        input integer delay_cycles,
        input integer stall_cycles,
        output logic [1:0] response
    );
        begin
            if (aw_first) begin
                send_aw(addr);
                repeat (delay_cycles) @(negedge ACLK);
                send_w(data, strb);
            end
            else begin
                send_w(data, strb);
                repeat (delay_cycles) @(negedge ACLK);
                send_aw(addr);
            end

            // Wait for write response
            wait (S_AXI_BVALID === 1'b1);

            response = S_AXI_BRESP;

            // Check response stability during backpressure
            repeat (stall_cycles) begin
                @(negedge ACLK);

                if (S_AXI_BVALID !== 1'b1)
                    $fatal(1, "BVALID dropped during backpressure");

                if (S_AXI_BRESP !== response)
                    $fatal(1, "BRESP changed during backpressure");
            end

            // Accept write response
            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_BVALID !== 1'b1);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;
        end
    endtask


    // ---------------------------------------------------------
    // Perform a read transaction
    // stall_cycles: number of cycles to hold RREADY low
    // ---------------------------------------------------------
    task automatic read_transaction(
        input logic [ADDR_WIDTH-1:0] addr,
        input integer stall_cycles,
        output logic [DATA_WIDTH-1:0] data,
        output logic [1:0] response
    );
        begin
            @(negedge ACLK);
            S_AXI_ARADDR  = addr;
            S_AXI_ARVALID = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            // Wait for read response
            wait (S_AXI_RVALID === 1'b1);

            data     = S_AXI_RDATA;
            response = S_AXI_RRESP;

            // Check response stability during backpressure
            repeat (stall_cycles) begin
                @(negedge ACLK);

                if (S_AXI_RVALID !== 1'b1)
                    $fatal(1, "RVALID dropped during backpressure");

                if (S_AXI_RDATA !== data)
                    $fatal(1, "RDATA changed during backpressure");

                if (S_AXI_RRESP !== response)
                    $fatal(1, "RRESP changed during backpressure");
            end

            // Accept read response
            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_RVALID !== 1'b1);

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;
        end
    endtask


    // ---------------------------------------------------------
    // Check expected read data and response
    // ---------------------------------------------------------
    task automatic check_read(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] expected_data,
        input logic [1:0] expected_resp,
        input integer stall_cycles
    );
        begin
            read_transaction(
                addr,
                stall_cycles,
                read_data,
                read_resp
            );

            if (read_data !== expected_data)
                $fatal(1,
                    "Read data mismatch at address %h: expected %h, got %h",
                    addr, expected_data, read_data);

            if (read_resp !== expected_resp)
                $fatal(1,
                    "Read response mismatch at address %h: expected %b, got %b",
                    addr, expected_resp, read_resp);

            test_count = test_count + 1;
            $display("[PASS] Read address=%h data=%h response=%b",
                     addr, read_data, read_resp);
        end
    endtask


    // ---------------------------------------------------------
    // Check expected write response
    // ---------------------------------------------------------
    task automatic check_write(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strb,
        input logic aw_first,
        input integer delay_cycles,
        input logic [1:0] expected_resp,
        input integer stall_cycles
    );
        begin
            write_transaction(
                addr,
                data,
                strb,
                aw_first,
                delay_cycles,
                stall_cycles,
                write_resp
            );

            if (write_resp !== expected_resp)
                $fatal(1,
                    "Write response mismatch at address %h: expected %b, got %b",
                    addr, expected_resp, write_resp);

            test_count = test_count + 1;
            $display("[PASS] Write address=%h data=%h strb=%b response=%b",
                     addr, data, strb, write_resp);
        end
    endtask


    // ---------------------------------------------------------
    // Initialize testbench signals
    // ---------------------------------------------------------
    initial begin
        ARESETn      = 1'b0;

        S_AXI_AWADDR  = '0;
        S_AXI_AWVALID = 1'b0;

        S_AXI_WDATA   = '0;
        S_AXI_WSTRB   = '0;
        S_AXI_WVALID  = 1'b0;

        S_AXI_BREADY  = 1'b0;

        S_AXI_ARADDR  = '0;
        S_AXI_ARVALID = 1'b0;

        S_AXI_RREADY  = 1'b0;

        test_count = 0;

        // Apply reset
        repeat (3) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1'b1;

        repeat (2) @(posedge ACLK);


        // =====================================================
        // TEST 1: Reset values
        // =====================================================
        $display("\nTEST 1: Reset values");

        check_read('h00, 'h00000000, RESP_OKAY, 0);
        check_read('h3C, 'h00000000, RESP_OKAY, 0);


        // =====================================================
        // TEST 2: Basic write and read
        // =====================================================
        $display("\nTEST 2: Basic write and read");

        check_write(
            'h00, 'h12345678, 4'b1111,
            1'b1, 0, RESP_OKAY, 0
        );

        check_read('h00, 'h12345678, RESP_OKAY, 0);


        // =====================================================
        // TEST 3: AW arrives before W
        // =====================================================
        $display("\nTEST 3: Independent AW/W - AW first");

        check_write(
            'h04, 'hAABBCCDD, 4'b1111,
            1'b1, 3, RESP_OKAY, 0
        );

        check_read('h04, 'hAABBCCDD, RESP_OKAY, 0);


        // =====================================================
        // TEST 4: W arrives before AW
        // =====================================================
        $display("\nTEST 4: Independent AW/W - W first");

        check_write(
            'h08, 'h11223344, 4'b1111,
            1'b0, 2, RESP_OKAY, 0
        );

        check_read('h08, 'h11223344, RESP_OKAY, 0);


        // =====================================================
        // TEST 5: Byte strobes
        // =====================================================
        $display("\nTEST 5: Byte strobes");

        // Initial value: 0x11223344
        // Update byte lane 0 only: 0x112233AA
        check_write(
            'h08, 'h000000AA, 4'b0001,
            1'b1, 0, RESP_OKAY, 0
        );

        check_read('h08, 'h112233AA, RESP_OKAY, 0);

        // Update byte lane 2 only: 0x11BB33AA
        check_write(
            'h08, 'h00BB0000, 4'b0100,
            1'b1, 0, RESP_OKAY, 0
        );

        check_read('h08, 'h11BB33AA, RESP_OKAY, 0);


        // =====================================================
        // TEST 6: Invalid and unaligned addresses
        // =====================================================
        $display("\nTEST 6: Invalid addresses");

        // Address 0x02 is unaligned
        check_read('h02, 'h00000000, RESP_SLVERR, 0);

        // Address 0x40 is outside the 16-register map
        check_read('h40, 'h00000000, RESP_SLVERR, 0);

        // Invalid writes must return SLVERR
        check_write(
            'h02, 'hFFFFFFFF, 4'b1111,
            1'b1, 0, RESP_SLVERR, 0
        );

        check_write(
            'h40, 'hFFFFFFFF, 4'b1111,
            1'b1, 0, RESP_SLVERR, 0
        );

        // Confirm invalid writes did not modify valid register
        check_read('h00, 'h12345678, RESP_OKAY, 0);


        // =====================================================
        // TEST 7: Read response backpressure
        // =====================================================
        $display("\nTEST 7: Read response backpressure");

        check_read('h00, 'h12345678, RESP_OKAY, 3);


        // =====================================================
        // TEST 8: Write response backpressure
        // =====================================================
        $display("\nTEST 8: Write response backpressure");

        check_write(
            'h0C, 'hDEADBEEF, 4'b1111,
            1'b1, 0, RESP_OKAY, 3
        );

        check_read('h0C, 'hDEADBEEF, RESP_OKAY, 0);


        // =====================================================
        // TEST 9: Simultaneous read and write to same address
        // =====================================================
        $display("\nTEST 9: Simultaneous read and write");

        // First initialize register 0x10
        check_write(
            'h10, 'h11112222, 4'b1111,
            1'b1, 0, RESP_OKAY, 0
        );

        // Accept AW and W independently.
        // BREADY remains low, so the write response is held.
        send_aw('h10);
        send_w('hAAAABBBB, 4'b1111);

        // send_w() returns at the falling edge.
        // Assert ARVALID immediately, before the next rising edge.
        S_AXI_ARADDR  = 'h10;
        S_AXI_ARVALID = 1'b1;

        // Check ARREADY BEFORE the handshake edge.
        if (S_AXI_ARREADY !== 1'b1)
            $fatal(1, "ARREADY was not high before simultaneous access");

        // At this rising edge:
        // 1. Read controller captures the OLD value.
        // 2. Register bank commits the NEW value.
        @(posedge ACLK);

        // Deassert ARVALID at the following falling edge.
        @(negedge ACLK);
        S_AXI_ARVALID = 1'b0;

        // Wait for read response.
        wait (S_AXI_RVALID === 1'b1);

        // Verify old value was captured.
        if (S_AXI_RDATA !== 32'h11112222)
            $fatal(1,
                "Simultaneous read/write failed: expected old value 11112222, got %h",
                S_AXI_RDATA);

        if (S_AXI_RRESP !== RESP_OKAY)
            $fatal(1, "Unexpected read response during simultaneous access");

        // Accept read response.
        @(negedge ACLK);
        S_AXI_RREADY = 1'b1;

        @(posedge ACLK);

        @(negedge ACLK);
        S_AXI_RREADY = 1'b0;

        // Accept write response.
        wait (S_AXI_BVALID === 1'b1);

        if (S_AXI_BRESP !== RESP_OKAY)
            $fatal(1, "Unexpected write response during simultaneous access");

        @(negedge ACLK);
        S_AXI_BREADY = 1'b1;

        @(posedge ACLK);

        @(negedge ACLK);
        S_AXI_BREADY = 1'b0;

        test_count = test_count + 1;
        $display("[PASS] Simultaneous read/write returned old value");

        // Verify the new value was committed.
        check_read('h10, 32'hAAAABBBB, RESP_OKAY, 0);


        // =====================================================
        // TEST SUMMARY
        // =====================================================
        $display("\n======================================");
        $display(" ALL TESTS PASSED");
        $display(" Total checks: %0d", test_count);
        $display("======================================");

        $finish;
    end

endmodule
