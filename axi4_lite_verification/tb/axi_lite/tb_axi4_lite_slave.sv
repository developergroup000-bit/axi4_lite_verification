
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

    logic [DATA_WIDTH-1:0] concurrent_read_data;
    logic [1:0] concurrent_read_resp;
    logic [1:0] concurrent_write_resp;

    integer test_count;

    integer aw_stall_checks = 0;
    integer w_stall_checks  = 0;
    integer b_stall_checks  = 0;
    integer ar_stall_checks = 0;
    integer r_stall_checks  = 0;

    logic aw_stall_prev, w_stall_prev;
    logic b_stall_prev, ar_stall_prev, r_stall_prev;

    logic [31:0] awaddr_prev, wdata_prev, araddr_prev;
    logic [3:0]  wstrb_prev;
    logic [1:0]  bresp_prev, rresp_prev;
    logic [31:0] rdata_prev;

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

    // AXI protocol stability monitor
    always @(posedge ACLK) begin
        if (!ARESETn) begin
            aw_stall_prev <= 0;
            w_stall_prev  <= 0;
            b_stall_prev  <= 0;
            ar_stall_prev <= 0;
            r_stall_prev  <= 0;
        end
        else begin

            // AW channel
            if (aw_stall_prev) begin
                if (S_AXI_AWVALID !== 1'b1 ||
                    S_AXI_AWADDR !== awaddr_prev)
                    $fatal(1, "AXI AW stability violation");

                aw_stall_checks = aw_stall_checks + 1;
            end

            // W channel
            if (w_stall_prev) begin
                if (S_AXI_WVALID !== 1'b1 ||
                    S_AXI_WDATA !== wdata_prev ||
                    S_AXI_WSTRB !== wstrb_prev)
                    $fatal(1, "AXI W stability violation");

                w_stall_checks = w_stall_checks + 1;
            end

            // B channel
            if (b_stall_prev) begin
                if (S_AXI_BVALID !== 1'b1 ||
                    S_AXI_BRESP !== bresp_prev)
                    $fatal(1, "AXI B stability violation");

                b_stall_checks = b_stall_checks + 1;
            end

            // AR channel
            if (ar_stall_prev) begin
                if (S_AXI_ARVALID !== 1'b1 ||
                    S_AXI_ARADDR !== araddr_prev)
                    $fatal(1, "AXI AR stability violation");

                ar_stall_checks = ar_stall_checks + 1;
            end

            // R channel
            if (r_stall_prev) begin
                if (S_AXI_RVALID !== 1'b1 ||
                    S_AXI_RDATA !== rdata_prev ||
                    S_AXI_RRESP !== rresp_prev)
                    $fatal(1, "AXI R stability violation");

                r_stall_checks = r_stall_checks + 1;
            end

            // Save current-cycle stall conditions and payloads.
            aw_stall_prev <= S_AXI_AWVALID && !S_AXI_AWREADY;
            w_stall_prev  <= S_AXI_WVALID  && !S_AXI_WREADY;
            b_stall_prev  <= S_AXI_BVALID  && !S_AXI_BREADY;
            ar_stall_prev <= S_AXI_ARVALID && !S_AXI_ARREADY;
            r_stall_prev  <= S_AXI_RVALID  && !S_AXI_RREADY;

            awaddr_prev <= S_AXI_AWADDR;
            wdata_prev  <= S_AXI_WDATA;
            wstrb_prev  <= S_AXI_WSTRB;
            bresp_prev  <= S_AXI_BRESP;
            araddr_prev <= S_AXI_ARADDR;
            rdata_prev  <= S_AXI_RDATA;
            rresp_prev  <= S_AXI_RRESP;
        end
    end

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

            $display("[DEBUG] ARVALID asserted, address=%h", addr);

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            $display("[DEBUG] Read address accepted");

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            $display("[DEBUG] Waiting for RVALID");

            wait (S_AXI_RVALID === 1'b1);

            $display("[DEBUG] RVALID received");

            data     = S_AXI_RDATA;
            response = S_AXI_RRESP;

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

            $display("[DEBUG] RREADY asserted");

            // Wait until the slave clears RVALID after handshake.
            do begin
                @(posedge ACLK);
            end while (S_AXI_RVALID !== 1'b0);

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;

            $display("[DEBUG] Read response handshake completed");
            $display("[DEBUG] RREADY asserted: RVALID=%b RREADY=%b",
                    S_AXI_RVALID, S_AXI_RREADY);

            repeat (5) begin
                @(posedge ACLK);
                $display("[DEBUG] Clock edge: RVALID=%b RREADY=%b",
                        S_AXI_RVALID, S_AXI_RREADY);
            end

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;

            $display("[DEBUG] Read transaction completed");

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


    task automatic randomized_write_test;
        integer aw_delay;
        integer w_delay;
        logic [31:0] random_data;
        logic [1:0] response;
        logic [31:0] test_addr;
        integer seed;
        integer i;

        begin
            $display("\nTEST 13: Randomized AW/W arrival delays");
            seed = 32'h12345678;
            for (i = 0; i < 10; i = i + 1) begin

                // Generate independent delays from 0 to 5 cycles.
                aw_delay   = $urandom(seed) % 6;
                w_delay    = $urandom(seed) % 6;

                // Generate random write data.
                random_data = $urandom(seed);
                
                // Select a valid register address (0x28 to 0x3C).
                test_addr = 32'h28 + ((i % 6) * 4);

                $display(
                    "[INFO] Transaction %0d: AW delay=%0d, W delay=%0d, data=%h",
                    i, aw_delay, w_delay, random_data
                );

                fork
                    begin
                        repeat (aw_delay) @(negedge ACLK);
                        send_aw(test_addr);
                    end

                    begin
                        repeat (w_delay) @(negedge ACLK);
                        send_w(random_data, 4'b1111);
                    end
                join

                // Wait for write response.
                wait (S_AXI_BVALID === 1'b1);

                response = S_AXI_BRESP;

                if (response !== RESP_OKAY)
                    $fatal(1, "Random write %0d failed", i);

                // Accept response.
                @(negedge ACLK);
                S_AXI_BREADY = 1'b1;

                @(posedge ACLK);

                @(negedge ACLK);
                S_AXI_BREADY = 1'b0;

                // Verify written data.
                check_read(test_addr,
                    random_data,
                    RESP_OKAY,
                    0
                );

                test_count = test_count + 1;

                $display("[PASS] Randomized write transaction %0d", i);
            end
        end
    endtask

    task automatic randomized_response_backpressure_test;

        integer seed;
        integer b_stall;
        integer r_stall;
        integer k;

        logic [31:0] expected_data;
        logic [31:0] held_rdata;
        logic [1:0]  held_bresp;
        logic [1:0]  held_rresp;

        begin
            $display("\nTEST 14: Randomized response backpressure");

            seed = 32'h12345678;
            expected_data = 32'hABCD1234;

            // Keep response READY signals low initially.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;
            S_AXI_RREADY = 1'b0;

            // --------------------------------
            // PART 1: Randomized B-channel stall
            // --------------------------------

            $display("\n[INFO] Testing write response backpressure");

            // Send a write transaction.
            send_aw(32'h28);
            send_w(expected_data, 4'b1111);

            // Wait until the slave generates BVALID.
            wait (S_AXI_BVALID === 1'b1);

            held_bresp = S_AXI_BRESP;

            // Generate random stall duration: 0 to 5 cycles.
            b_stall = $urandom(seed) % 6;

            $display("[INFO] B-channel stall cycles = %0d", b_stall);

            // Verify response remains stable during the stall.
            for (k = 0; k < b_stall; k = k + 1) begin
                @(posedge ACLK);

                if (S_AXI_BVALID !== 1'b1)
                    $fatal(1, "BVALID dropped during backpressure");

                if (S_AXI_BRESP !== held_bresp)
                    $fatal(1, "BRESP changed during backpressure");
            end

            // Accept the write response.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            if (held_bresp !== RESP_OKAY)
                $fatal(1, "Unexpected BRESP");

            test_count = test_count + 1;

            $display("[PASS] B-channel response remained stable");


            // --------------------------------
            // PART 2: Randomized R-channel stall
            // --------------------------------

            $display("\n[INFO] Testing read response backpressure");

            // Send a read transaction.
            @(negedge ACLK);
            S_AXI_ARADDR  = 32'h28;
            S_AXI_ARVALID = 1'b1;

            // Wait for AR handshake.
            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            // Wait until the slave generates RVALID.
            wait (S_AXI_RVALID === 1'b1);

            held_rdata = S_AXI_RDATA;
            held_rresp = S_AXI_RRESP;

            // Generate random stall duration: 0 to 5 cycles.
            r_stall = $urandom(seed) % 6;

            $display("[INFO] R-channel stall cycles = %0d", r_stall);

            // Verify response remains stable during the stall.
            for (k = 0; k < r_stall; k = k + 1) begin
                @(posedge ACLK);

                if (S_AXI_RVALID !== 1'b1)
                    $fatal(1, "RVALID dropped during backpressure");

                if (S_AXI_RDATA !== held_rdata)
                    $fatal(1, "RDATA changed during backpressure");

                if (S_AXI_RRESP !== held_rresp)
                    $fatal(1, "RRESP changed during backpressure");
            end

            // Accept the read response.
            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;

            // Check returned data and response.
            if (held_rdata !== expected_data)
                $fatal(1, "Read data mismatch: expected=%h actual=%h",
                    expected_data, held_rdata);

            if (held_rresp !== RESP_OKAY)
                $fatal(1, "Unexpected RRESP");

            test_count = test_count + 1;

            $display("[PASS] R-channel response remained stable");
            $display("[PASS] Read data verified: %h", held_rdata);

        end
    endtask

    task automatic zero_strobe_write_test;

        logic [31:0] original_data;

        begin
            $display("\nTEST 15: Zero-byte-strobe write");

            original_data = 32'hA5B6C7D8;

            // Step 1: Write initial data.
            send_aw(32'h38);
            send_w(original_data, 4'b1111);

            wait (S_AXI_BVALID === 1'b1);

            if (S_AXI_BRESP !== RESP_OKAY)
                $fatal(1, "Initial write failed");

            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            test_count = test_count + 1;

            $display("[PASS] Initial register value written: %h",
                    original_data);


            // Step 2: Attempt write with zero byte strobes.
            send_aw(32'h38);
            send_w(32'hFFFFFFFF, 4'b0000);

            wait (S_AXI_BVALID === 1'b1);

            if (S_AXI_BRESP !== RESP_OKAY)
                $fatal(1, "Zero-strobe write returned incorrect response");

            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            test_count = test_count + 1;

            $display("[PASS] Zero-strobe write returned OKAY");


            // Step 3: Verify register value did not change.
            check_read(
                32'h38,
                original_data,
                RESP_OKAY,
                0
            );

            $display("[PASS] Register unchanged after zero-strobe write");

        end
    endtask

    task automatic reset_pending_transaction_test;

        begin
            $display("\nTEST 16: Reset during pending transactions");

            // --------------------------------
            // PART 1: Reset during pending write response
            // --------------------------------

            $display("[INFO] Testing reset during pending B response");

            // Prepare write response.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            send_aw(32'h00);
            send_w(32'hDEADBEEF, 4'b1111);

            wait (S_AXI_BVALID === 1'b1);

            if (S_AXI_BVALID !== 1'b1)
                $fatal(1, "BVALID was not generated");

                        // Assert reset while BVALID is pending.
            @(negedge ACLK);
            ARESETn = 1'b0;

            // Verify asynchronous reset before the next rising edge.
            #1;

            if (S_AXI_BVALID !== 1'b0)
                $fatal(1, "[FAIL] BVALID was not asynchronously cleared");

            if (S_AXI_BRESP !== RESP_OKAY)
                $fatal(1, "[FAIL] BRESP was not asynchronously reset");

            if (dut.u_write_ctrl.aw_captured !== 1'b0)
                $fatal(1, "[FAIL] AW capture state was not asynchronously cleared");

            if (dut.u_write_ctrl.w_captured !== 1'b0)
                $fatal(1, "[FAIL] W capture state was not asynchronously cleared");

            if (dut.u_write_ctrl.awaddr_reg !== 32'h00000000)
                $fatal(1, "[FAIL] AW address register was not asynchronously cleared");

            if (dut.u_write_ctrl.wdata_reg !== 32'h00000000)
                $fatal(1, "[FAIL] W data register was not asynchronously cleared");

            if (dut.u_write_ctrl.wstrb_reg !== 4'b0000)
                $fatal(1, "[FAIL] W strobe register was not asynchronously cleared");

            $display("[PASS] Write response and captured state reset asynchronously");

            repeat (2) @(negedge ACLK);

            if (S_AXI_BVALID !== 1'b0)
                $fatal(1, "BVALID not cleared by reset");

            test_count = test_count + 1;

            $display("[PASS] Pending B response cleared by reset");

            // Release reset.
            ARESETn = 1'b1;

            repeat (2) @(negedge ACLK);


            // --------------------------------
            // PART 2: Reset during pending read response
            // --------------------------------

            $display("[INFO] Testing reset during pending R response");

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;
            S_AXI_ARADDR = 32'h00;
            S_AXI_ARVALID = 1'b1;

            // Wait for AR handshake.
            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            // Assert reset while RVALID is pending.
            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (2) @(negedge ACLK);

            if (S_AXI_RVALID !== 1'b0)
                $fatal(1, "RVALID not cleared by reset");

            test_count = test_count + 1;

            $display("[PASS] Pending R response cleared by reset");

            // Release reset.
            ARESETn = 1'b1;

            repeat (2) @(negedge ACLK);

            // Verify register contents reset to zero.
            check_read(
                32'h00,
                32'h00000000,
                RESP_OKAY,
                0
            );

            $display("[PASS] Register contents cleared by reset");

        end
    endtask

    task automatic protocol_stability_test;
        begin
            $display("\nTEST 17: AXI protocol stability checks");

            // ---------------------------------------
            // PART 1: AW and W channel stalls
            // ---------------------------------------

            $display("\n[INFO] Testing AW/W stability");

            // Keep B response pending.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            // First write generates a pending B response.
            send_aw(32'h00);
            send_w(32'h12345678, 4'b1111);

            wait (S_AXI_BVALID === 1'b1);

            // Present the next write while AWREADY/WREADY are low.
            @(negedge ACLK);
            S_AXI_AWADDR  = 32'h04;
            S_AXI_AWVALID = 1'b1;

            S_AXI_WDATA   = 32'hAABBCCDD;
            S_AXI_WSTRB   = 4'b1111;
            S_AXI_WVALID  = 1'b1;

            // Hold both channels stalled for three cycles.
            repeat (3) begin
                @(posedge ACLK);

                if (S_AXI_AWREADY !== 1'b0)
                    $fatal(1, "Expected AWREADY low during B stall");

                if (S_AXI_WREADY !== 1'b0)
                    $fatal(1, "Expected WREADY low during B stall");
            end

            // Release the previous B response.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            // Wait for the next AW and W handshakes.
            do begin
                @(posedge ACLK);
            end while (S_AXI_AWREADY !== 1'b1 ||
                    S_AXI_WREADY  !== 1'b1);

            @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;
            S_AXI_WVALID  = 1'b0;
            S_AXI_BREADY  = 1'b0;

            // Accept the second write response.
            wait (S_AXI_BVALID === 1'b1);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            $display("[PASS] AW/W master-side stall checks");


            // ---------------------------------------
            // PART 2: AR channel stall
            // ---------------------------------------

            $display("\n[INFO] Testing AR stability");

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;

            // First read generates a pending R response.
            S_AXI_ARADDR  = 32'h00;
            S_AXI_ARVALID = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            // Present another read while RVALID is pending.
            @(negedge ACLK);
            S_AXI_ARADDR  = 32'h04;
            S_AXI_ARVALID = 1'b1;

            // Hold AR stalled for three cycles.
            repeat (3) begin
                @(posedge ACLK);

                if (S_AXI_ARREADY !== 1'b0)
                    $fatal(1, "Expected ARREADY low during R stall");
            end

            // Release the previous R response.
            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            @(posedge ACLK);

            // Wait for the second AR handshake.
            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;
            S_AXI_RREADY  = 1'b0;

            // Accept the second read response.
            wait (S_AXI_RVALID === 1'b1);

            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            @(posedge ACLK);

            @(negedge ACLK);
            S_AXI_RREADY = 1'b0;

            $display("[PASS] AR master-side stall checks");


            // ---------------------------------------
            // PART 3: Check monitor results
            // ---------------------------------------

            if (aw_stall_checks == 0 ||
                w_stall_checks  == 0 ||
                b_stall_checks == 0 ||
                ar_stall_checks == 0 ||
                r_stall_checks  == 0)
                $fatal(1, "Protocol stability checks incomplete");

            $display("\n[INFO] Protocol stability monitor results");
            $display("[INFO] AW checks = %0d", aw_stall_checks);
            $display("[INFO] W  checks = %0d", w_stall_checks);
            $display("[INFO] B  checks = %0d", b_stall_checks);
            $display("[INFO] AR checks = %0d", ar_stall_checks);
            $display("[INFO] R  checks = %0d", r_stall_checks);

            test_count = test_count + 1;

            $display("[PASS] All five AXI channels passed stability checks");
        end
    endtask

    task automatic address_decode_isolation_test;

        integer i;
        logic [31:0] expected_data [0:15];

        begin
            $display("\nTEST 18: Address decoding and register isolation");

            // ---------------------------------------
            // PART 1: Write unique data to all registers
            // ---------------------------------------

            $display("\n[INFO] Writing unique data to all 16 registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected_data[i] =
                    32'hA5000000 ^ (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected_data[i],
                    4'b1111,
                    1,
                    0,
                    RESP_OKAY,
                    0
                );

            end

            // ---------------------------------------
            // PART 2: Read and verify all registers
            // ---------------------------------------

            $display("\n[INFO] Verifying register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected_data[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("[PASS] All 16 registers contain their expected values");


            // ---------------------------------------
            // PART 3: Invalid address writes
            // ---------------------------------------

            $display("\n[INFO] Testing invalid address writes");

            check_write(
                32'h00000002,
                32'hFFFFFFFF,
                4'b1111,
                1,
                0,
                RESP_SLVERR,
                0
            );

            check_write(
                32'h00000040,
                32'hFFFFFFFF,
                4'b1111,
                1,
                0,
                RESP_SLVERR,
                0
            );


            // ---------------------------------------
            // PART 4: Verify boundary registers
            // ---------------------------------------

            $display("\n[INFO] Checking first and last registers");

            check_read(
                32'h00000000,
                expected_data[0],
                RESP_OKAY,
                0
            );

            check_read(
                32'h0000003C,
                expected_data[15],
                RESP_OKAY,
                0
            );

            $display("[PASS] Invalid writes did not corrupt boundary registers");

            test_count = test_count + 1;

            $display("[PASS] Address decoding and register isolation verified");

        end

    endtask

    task automatic byte_strobe_combinations_test;

        integer i;
        integer lane;

        logic [3:0]  strobe;
        logic [31:0] initial_data;
        logic [31:0] write_data;
        logic [31:0] expected_data;

        begin
            $display("\nTEST 19: Byte-enable and partial-write verification");

            initial_data = 32'h11223344;
            write_data   = 32'hAABBCCDD;

            // Test all 16 possible WSTRB combinations.
            for (i = 0; i < 16; i = i + 1) begin

                strobe = i;

                $display("\n[INFO] Testing WSTRB = %b", strobe);

                // Initialize register before each test.
                check_write(
                    32'h00,
                    initial_data,
                    4'b1111,
                    1,
                    0,
                    RESP_OKAY,
                    0
                );

                // Calculate expected result.
                expected_data = initial_data;

                for (lane = 0; lane < 4; lane = lane + 1) begin
                    if (strobe[lane]) begin
                        expected_data[lane*8 +: 8] =
                            write_data[lane*8 +: 8];
                    end
                end

                // Perform partial write.
                check_write(
                    32'h00,
                    write_data,
                    strobe,
                    1,
                    0,
                    RESP_OKAY,
                    0
                );

                // Verify register contents.
                check_read(
                    32'h00,
                    expected_data,
                    RESP_OKAY,
                    0
                );

                $display(
                    "[PASS] WSTRB=%b expected_data=%h",
                    strobe,
                    expected_data
                );

            end

            $display("\n[PASS] All 16 WSTRB combinations verified");

            test_count = test_count + 1;

        end

    endtask
 
    task automatic randomized_byte_strobe_test;

        integer i;
        integer lane;

        logic [31:0] initial_data;
        logic [31:0] write_data;
        logic [31:0] expected_data;
        logic [3:0]  strobe;

        begin
            $display("\nTEST 20: Randomized byte-strobe verification");

            for (i = 0; i < 20; i = i + 1) begin

                // Generate randomized values.
                initial_data = {$random, $random};
                write_data   = {$random, $random};
                strobe       = $random;

                // Initialize register.
                check_write(
                    32'h00,
                    initial_data,
                    4'b1111,
                    1, 0,
                    RESP_OKAY,
                    0
                );

                // Calculate expected value.
                expected_data = initial_data;

                for (lane = 0; lane < 4; lane = lane + 1) begin
                    if (strobe[lane]) begin
                        expected_data[lane*8 +: 8] =
                            write_data[lane*8 +: 8];
                    end
                end

                // Perform randomized partial write.
                check_write(
                    32'h00,
                    write_data,
                    strobe,
                    1, 0,
                    RESP_OKAY,
                    0
                );

                // Verify register contents.
                check_read(
                    32'h00,
                    expected_data,
                    RESP_OKAY,
                    0
                );

                $display(
                    "[PASS] Iteration=%0d WSTRB=%b Expected=%h",
                    i,
                    strobe,
                    expected_data
                );

            end

            $display("\n[PASS] Randomized byte-strobe verification completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_address_test;

        integer i;
        integer j;
        integer reg_index;
        integer lane;

        logic [31:0] expected [0:15];
        logic [31:0] write_data;
        logic [3:0]  strobe;
        logic [31:0] addr;

        begin
            $display("\nTEST 21: Randomized address verification");

            // Initialize all registers to zero.
            for (i = 0; i < 16; i = i + 1) begin
                expected[i] = 32'h00000000;

                check_write(
                    i * 4,
                    32'h00000000,
                    4'b1111,
                    1, 0,
                    RESP_OKAY,
                    0
                );
            end

            // Perform 40 randomized writes.
            for (i = 0; i < 40; i = i + 1) begin

                // Select a random register from 0 to 15.
                reg_index = $random;
                reg_index = reg_index & 15;

                addr = reg_index * 4;

                write_data = {$random, $random};
                strobe = $random;

                // Update expected register value.
                for (lane = 0; lane < 4; lane = lane + 1) begin
                    if (strobe[lane]) begin
                        expected[reg_index][lane*8 +: 8] =
                            write_data[lane*8 +: 8];
                    end
                end

                check_write(
                    addr,
                    write_data,
                    strobe,
                    1, 0,
                    RESP_OKAY,
                    0
                );

                $display(
                    "[INFO] Write %0d: address=%h strobe=%b",
                    i,
                    addr,
                    strobe
                );

            end

            // Verify all 16 registers.
            $display("\n[INFO] Verifying all register contents");

            for (j = 0; j < 16; j = j + 1) begin
                check_read(
                    j * 4,
                    expected[j],
                    RESP_OKAY,
                    0
                );
            end

            $display("\n[PASS] Randomized address verification completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic invalid_address_stress_test;

        integer i;
        integer j;
        integer reg_index;

        logic [31:0] invalid_addr;
        logic [31:0] write_data;
        logic [3:0]  strobe;
        logic [31:0] expected [0:15];
        logic [31:0] current_data;
        logic [1:0]  read_resp;

        begin
            $display("\nTEST 22: Invalid address stress testing");

            // Step 1: Save current contents of all valid registers.
            $display("\n[INFO] Saving current register contents");

            for (i = 0; i < 16; i = i + 1) begin

                read_transaction(
                    i * 4,
                    0,
                    current_data,
                    read_resp
                );

                if (read_resp !== 2'b00) begin
                    $display(
                        "[FAIL] Unexpected read response at address %h",
                        i * 4
                    );
                    $fatal(1);
                end

                expected[i] = current_data;

                $display(
                    "[INFO] Saved register[%0d] = %h",
                    i,
                    expected[i]
                );

            end

            // Step 2: Perform 40 invalid writes.
            $display("\n[INFO] Performing 40 invalid writes");

            for (i = 0; i < 40; i = i + 1) begin

                if (i < 20) begin
                    // Generate unaligned addresses.
                    reg_index = $random;
                    invalid_addr = ((reg_index & 15) * 4) +
                                (1 + (i % 3));
                end
                else begin
                    // Generate addresses beyond register range.
                    invalid_addr = 32'h40 + ((i - 20) * 4);
                end

                write_data = {$random, $random};
                strobe = $random;

                check_write(
                    invalid_addr,
                    write_data,
                    strobe,
                    1, 0,
                    RESP_SLVERR,
                    0
                );

            end

            // Step 3: Verify valid registers were not corrupted.
            $display("\n[INFO] Checking valid register contents");

            for (j = 0; j < 16; j = j + 1) begin

                check_read(
                    j * 4,
                    expected[j],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Invalid address stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_read_write_stress_test;

        integer i;
        integer j;
        integer write_index;
        integer read_index;

        logic [31:0] write_data;
        logic [3:0]  strobe;
        logic [31:0] expected [0:15];

        begin
            $display("\nTEST 23: Randomized read/write stress testing");

            // Step 1: Initialize all registers and reference model.
            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'h00000000;

                check_write(
                    i * 4,
                    32'h00000000,
                    4'hF,
                    1, 0,
                    RESP_OKAY,
                    0
                );

            end

            // Step 2: Perform 30 randomized write/read iterations.
            $display("\n[INFO] Starting randomized transactions");

            for (i = 0; i < 30; i = i + 1) begin

                // Select a random valid register.
                write_index = $random;
                write_index = write_index & 15;

                // Generate random write data and byte strobes.
                write_data = $random;
                strobe = $random;

                $display(
                    "\n[INFO] Iteration %0d: Write register[%0d], data=%h, strobe=%b",
                    i,
                    write_index,
                    write_data,
                    strobe
                );

                // Perform write transaction.
                check_write(
                    write_index * 4,
                    write_data,
                    strobe,
                    1, 0,
                    RESP_OKAY,
                    0
                );

                // Update reference model according to byte strobes.
                for (j = 0; j < 4; j = j + 1) begin
                    if (strobe[j]) begin
                        expected[write_index][j*8 +: 8] =
                            write_data[j*8 +: 8];
                    end
                end

                // Select a random register for reading.
                read_index = $random;
                read_index = read_index & 15;

                // Compare DUT read data against reference model.
                check_read(
                    read_index * 4,
                    expected[read_index],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized read/write stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic simultaneous_read_write_stress_test;

        integer i;

        logic [31:0] old_data;
        logic [31:0] new_data;
        logic [31:0] write_data;

        begin
            $display("\nTEST 24: Simultaneous read/write stress testing");

            // -------------------------------------------------
            // TEST 24.1: Initialize registers
            // -------------------------------------------------

            check_write(
                32'h00,
                32'h11112222,
                4'b1111,
                0, 0,
                RESP_OKAY,
                0
            );

            check_write(
                32'h04,
                32'h33334444,
                4'b1111,
                0, 0,
                RESP_OKAY,
                0
            );

            // -------------------------------------------------
            // TEST 24.2: Simultaneous read and write to
            // different addresses
            // -------------------------------------------------

            $display("\n[INFO] Read and write to different addresses");

            fork

                begin
                    check_read(
                        32'h00,
                        32'h11112222,
                        RESP_OKAY,
                        0
                    );
                end

                begin
                    check_write(
                        32'h04,
                        32'hAAAABBBB,
                        4'b1111,
                        0, 0,
                        RESP_OKAY,
                        0
                    );
                end

            join

            // Verify the written register.
            check_read(
                32'h04,
                32'hAAAABBBB,
                RESP_OKAY,
                0
            );

            // -------------------------------------------------
            // TEST 24.3: Simultaneous read and write to
            // the same address
            // -------------------------------------------------

            $display("\n[INFO] Read and write to the same address");

            old_data = 32'h55556666;
            new_data = 32'hDEADBEEF;

            check_write(
                32'h08,
                old_data,
                4'b1111,
                0, 0,
                RESP_OKAY,
                0
            );

            fork

                begin
                    // Read must capture the old value.
                    check_read(
                        32'h08,
                        old_data,
                        RESP_OKAY,
                        0
                    );
                end

                begin
                    // Write the new value simultaneously.
                    check_write(
                        32'h08,
                        new_data,
                        4'b1111,
                        0, 0,
                        RESP_OKAY,
                        0
                    );
                end

            join

            // Verify the new value was stored.
            check_read(
                32'h08,
                new_data,
                RESP_OKAY,
                0
            );

            // -------------------------------------------------
            // TEST 24.4: Repeated simultaneous transactions
            // -------------------------------------------------

            $display("\n[INFO] Repeated simultaneous transactions");

            for (i = 0; i < 10; i = i + 1) begin

                write_data = {$random, $random};

                fork

                    begin
                        check_read(
                            32'h00,
                            32'h11112222,
                            RESP_OKAY,
                            0
                        );
                    end

                    begin
                        check_write(
                            32'h04,
                            write_data,
                            4'b1111,
                            0, 0,
                            RESP_OKAY,
                            0
                        );
                    end

                join

                // Verify the latest written value.
                check_read(
                    32'h04,
                    write_data,
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Simultaneous read/write stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_concurrent_read_write_test;

        integer i;
        integer j;
        integer read_index;
        integer write_index;

        logic [31:0] expected [0:15];
        logic [31:0] write_data;
        logic [3:0]  strobe;

        begin
            $display("\nTEST 25: Randomized concurrent read/write testing");

            // -------------------------------------------------
            // Step 1: Initialize all registers and reference model
            // -------------------------------------------------

            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'h10000000 + (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected[i],
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // -------------------------------------------------
            // Step 2: Perform 20 randomized concurrent operations
            // -------------------------------------------------

            $display("\n[INFO] Running 20 randomized transactions");

            for (i = 0; i < 20; i = i + 1) begin

                // Select different read and write registers.
                read_index  = $urandom_range(0, 15);
                write_index = $urandom_range(0, 15);

                while (write_index == read_index) begin
                    write_index = $urandom_range(0, 15);
                end

                write_data = {$random, $random};
                strobe     = $urandom_range(0, 15);

                $display(
                    "[INFO] Iteration %0d: READ reg[%0d], WRITE reg[%0d], WSTRB=%b",
                    i,
                    read_index,
                    write_index,
                    strobe
                );

                // Run read and write concurrently.
                fork

                    begin
                        check_read(
                            read_index * 4,
                            expected[read_index],
                            RESP_OKAY,
                            0
                        );
                    end

                    begin
                        check_write(
                            write_index * 4,
                            write_data,
                            strobe,
                            0, 0,
                            RESP_OKAY,
                            0
                        );
                    end

                join

                // Update reference model after the write completes.
                for (j = 0; j < 4; j = j + 1) begin

                    if (strobe[j]) begin
                        expected[write_index][j*8 +: 8] =
                            write_data[j*8 +: 8];
                    end

                end

            end

            // -------------------------------------------------
            // Step 3: Verify all registers against reference model
            // -------------------------------------------------

            $display("\n[INFO] Verifying all register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized concurrent read/write test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_concurrent_backpressure_test;

        integer i;
        integer j;
        integer read_index;
        integer write_index;

        integer aw_delay;
        integer w_delay;
        integer b_delay;
        integer r_delay;

        logic [31:0] expected [0:15];
        logic [31:0] write_data;
        logic [3:0]  strobe;

        begin
            $display("\nTEST 26: Randomized concurrent transactions with backpressure");

            // -------------------------------------------------
            // Step 1: Initialize registers
            // -------------------------------------------------

            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'h20000000 + (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected[i],
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // -------------------------------------------------
            // Step 2: Randomized concurrent transactions
            // -------------------------------------------------

            $display("\n[INFO] Running 20 concurrent transactions");

            for (i = 0; i < 20; i = i + 1) begin

                // Select different read and write registers.
                read_index  = $urandom_range(0, 15);
                write_index = $urandom_range(0, 15);

                while (write_index == read_index) begin
                    write_index = $urandom_range(0, 15);
                end

                // Generate randomized transaction values.
                write_data = {$random, $random};
                strobe     = $urandom_range(0, 15);

                // Randomize channel delays from 0 to 5 cycles.
                aw_delay = $urandom_range(0, 5);
                w_delay  = $urandom_range(0, 5);
                b_delay  = $urandom_range(0, 5);
                r_delay  = $urandom_range(0, 5);

                $display(
                    "[INFO] Iteration %0d: READ=%h WRITE=%h AW=%0d W=%0d B=%0d R=%0d",
                    i,
                    read_index * 4,
                    write_index * 4,
                    aw_delay,
                    w_delay,
                    b_delay,
                    r_delay
                );

                fork

                    begin
                        check_read(
                            read_index * 4,
                            expected[read_index],
                            RESP_OKAY,
                            r_delay
                        );
                    end

                    begin
                        check_write(
                            write_index * 4,
                            write_data,
                            strobe,
                            aw_delay,
                            w_delay,
                            RESP_OKAY,
                            b_delay
                        );
                    end

                join

                // Update reference model after write completion.
                for (j = 0; j < 4; j = j + 1) begin

                    if (strobe[j]) begin
                        expected[write_index][j*8 +: 8] =
                            write_data[j*8 +: 8];
                    end

                end

            end

            // -------------------------------------------------
            // Step 3: Verify all registers
            // -------------------------------------------------

            $display("\n[INFO] Verifying all register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized concurrent backpressure test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic maximum_backpressure_stress_test;

        logic [31:0] read_data;
        logic [1:0]  write_resp;
        logic [1:0]  read_resp;

        begin
            $display("\nTEST 27: Maximum backpressure stress testing");

            // -------------------------------------------------
            // Step 1: Initialize test register
            // -------------------------------------------------

            check_write(
                32'h00,
                32'h12345678,
                4'b1111,
                0, 0,
                RESP_OKAY,
                0
            );

            // -------------------------------------------------
            // Step 2: B-channel backpressure for 20 cycles
            // -------------------------------------------------

            $display("\n[INFO] Testing B-channel backpressure");

            S_AXI_BREADY = 1'b0;

            write_transaction(
                32'h00,
                32'hAABBCCDD,
                4'b1111,
                1,          // AW first
                0,          // No AW/W delay
                20,         // Hold BREADY low for 20 cycles
                write_resp
            );

            if (write_resp !== RESP_OKAY) begin
                $display("[FAIL] Incorrect BRESP: %b", write_resp);
                $fatal(1);
            end

            // Verify write completed.
            check_read(
                32'h00,
                32'hAABBCCDD,
                RESP_OKAY,
                0
            );

            // -------------------------------------------------
            // Step 3: R-channel backpressure for 20 cycles
            // -------------------------------------------------

            $display("\n[INFO] Testing R-channel backpressure");

            S_AXI_RREADY = 1'b0;

            read_transaction(
                32'h00,
                20,         // Hold RREADY low for 20 cycles
                read_data,
                read_resp
            );

            if (read_resp !== RESP_OKAY) begin
                $display("[FAIL] Incorrect RRESP: %b", read_resp);
                $fatal(1);
            end

            if (read_data !== 32'hAABBCCDD) begin
                $display(
                    "[FAIL] Incorrect RDATA: expected AABBCCDD, got %h",
                    read_data
                );
                $fatal(1);
            end

            // -------------------------------------------------
            // Step 4: Final register verification
            // -------------------------------------------------

            check_read(
                32'h00,
                32'hAABBCCDD,
                RESP_OKAY,
                0
            );

            $display("\n[PASS] Maximum backpressure stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_invalid_address_test;

        integer i;
        integer j;
        integer reg_index;

        logic [31:0] invalid_addr;
        logic [31:0] write_data;
        logic [31:0] read_data;
        logic [31:0] expected [0:15];

        logic [3:0] strobe;
        logic [1:0] read_resp;

        begin
            $display("\nTEST 28: Randomized invalid-address testing");

            // -------------------------------------------------
            // Step 1: Save valid register contents
            // -------------------------------------------------

            $display("\n[INFO] Saving valid register contents");

            for (i = 0; i < 16; i = i + 1) begin

                read_transaction(
                    i * 4,
                    0,
                    read_data,
                    read_resp
                );

                if (read_resp !== RESP_OKAY) begin
                    $display("[FAIL] Valid register read failed at address %h", i * 4);
                    $fatal(1);
                end

                expected[i] = read_data;

                $display("[INFO] Saved register[%0d] = %h", i, expected[i]);

            end

            // -------------------------------------------------
            // Step 2: Randomized invalid writes
            // -------------------------------------------------

            $display("\n[INFO] Performing 20 invalid writes");

            for (i = 0; i < 20; i = i + 1) begin

                if (i < 10) begin
                    reg_index = $urandom_range(0, 15);
                    invalid_addr = (reg_index * 4) +
                                $urandom_range(1, 3);
                end
                else begin
                    invalid_addr = 32'h40 +
                                ($urandom_range(0, 100) * 4);
                end

                write_data = {$random, $random};
                strobe = $urandom_range(0, 15);

                check_write(
                    invalid_addr,
                    write_data,
                    strobe,
                    1, 0,
                    RESP_SLVERR,
                    0
                );

            end

            // -------------------------------------------------
            // Step 3: Randomized invalid reads
            // -------------------------------------------------

            $display("\n[INFO] Performing 20 invalid reads");

            for (i = 0; i < 20; i = i + 1) begin

                if (i < 10) begin
                    reg_index = $urandom_range(0, 15);
                    invalid_addr = (reg_index * 4) +
                                $urandom_range(1, 3);
                end
                else begin
                    invalid_addr = 32'h40 +
                                ($urandom_range(0, 100) * 4);
                end

                check_read(
                    invalid_addr,
                    32'h00000000,
                    RESP_SLVERR,
                    0
                );

            end

            // -------------------------------------------------
            // Step 4: Verify valid registers remain unchanged
            // -------------------------------------------------

            $display("\n[INFO] Verifying valid register integrity");

            for (j = 0; j < 16; j = j + 1) begin

                check_read(
                    j * 4,
                    expected[j],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized invalid-address test completed");

            test_count = test_count + 1;

        end

    endtask


    task automatic randomized_read_write_test;

        integer i;
        integer reg_index;
        integer operation;
        integer stall_cycles;

        logic [31:0] write_data;
        logic [31:0] expected [0:15];

        begin
            $display("\nTEST 29: Randomized read/write interleaving");

            // -------------------------------------------------
            // Step 1: Initialize all registers
            // -------------------------------------------------

            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'hA5000000 ^ (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected[i],
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // -------------------------------------------------
            // Step 2: Randomized reads and writes
            // -------------------------------------------------

            $display("\n[INFO] Performing 100 randomized operations");

            for (operation = 0; operation < 100; operation = operation + 1) begin

                reg_index = $urandom_range(0, 15);
                stall_cycles = $urandom_range(0, 3);

                if ($urandom_range(0, 1) == 1) begin

                    // Randomized write

                    write_data = {$random, $random};

                    check_write(
                        reg_index * 4,
                        write_data,
                        4'b1111,
                        $urandom_range(0, 3),
                        $urandom_range(0, 3),
                        RESP_OKAY,
                        stall_cycles
                    );

                    expected[reg_index] = write_data;

                end
                else begin

                    // Randomized read

                    check_read(
                        reg_index * 4,
                        expected[reg_index],
                        RESP_OKAY,
                        stall_cycles
                    );

                end

            end

            // -------------------------------------------------
            // Step 3: Verify all registers
            // -------------------------------------------------

            $display("\n[INFO] Verifying final register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized read/write interleaving completed");

            test_count = test_count + 1;

        end

    endtask


    task automatic randomized_simultaneous_read_write_test;

        integer i;
        integer read_index;
        integer write_index;

        logic [31:0] write_data;
        logic [31:0] expected [0:15];

        logic [31:0] read_data;
        logic [1:0]  read_resp;

        begin
            $display("\nTEST 30: Randomized simultaneous read/write testing");

            // -------------------------------------------------
            // Step 1: Initialize registers
            // -------------------------------------------------

            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'hB6000000 ^ (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected[i],
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // -------------------------------------------------
            // Step 2: Randomized simultaneous transactions
            // -------------------------------------------------

            $display("\n[INFO] Performing 50 simultaneous read/write operations");

            for (i = 0; i < 50; i = i + 1) begin

                read_index  = $urandom_range(0, 15);
                write_index = $urandom_range(0, 15);

                write_data = {$random, $random};

                // Read and write transactions begin together.
                // Read must return the value before this write
                // when both target the same register.

                fork

                    begin
                        read_transaction(
                            read_index * 4,
                            0,
                            read_data,
                            read_resp
                        );
                    end

                    begin
                        check_write(
                            write_index * 4,
                            write_data,
                            4'b1111,
                            $urandom_range(0, 2),
                            $urandom_range(0, 2),
                            RESP_OKAY,
                            0
                        );
                    end

                join

                // Check the read response and expected old value.
                if (read_resp !== RESP_OKAY) begin
                    $display("[FAIL] Unexpected read response");
                    $fatal(1);
                end

                if (read_data !== expected[read_index]) begin
                    $display("[FAIL] Simultaneous read mismatch at address %h", read_index * 4);
                    $display("Expected = %h, Actual = %h",
                            expected[read_index], read_data);
                    $fatal(1);
                end

                // Update the expected model after both transactions.
                expected[write_index] = write_data;

            end

            // -------------------------------------------------
            // Step 3: Verify final register contents
            // -------------------------------------------------

            $display("\n[INFO] Verifying final register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized simultaneous read/write test completed");

            test_count = test_count + 1;

        end

    endtask


    task automatic randomized_byte_strobe_stress_test;

        integer i;
        integer reg_index;
        integer byte_index;

        logic [31:0] write_data;
        logic [3:0]  strobe;
        logic [31:0] expected [0:15];

        begin
            $display("\nTEST 31: Randomized byte-strobe stress testing");

            // Step 1: Initialize registers

            $display("\n[INFO] Initializing registers");

            for (i = 0; i < 16; i = i + 1) begin

                expected[i] = 32'hC7000000 ^ (i * 32'h01010101);

                check_write(
                    i * 4,
                    expected[i],
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // Step 2: Randomized partial writes

            $display("\n[INFO] Performing 100 randomized byte writes");

            for (i = 0; i < 100; i = i + 1) begin

                reg_index = $urandom_range(0, 15);
                write_data = {$random, $random};
                strobe = $urandom_range(0, 15);

                check_write(
                    reg_index * 4,
                    write_data,
                    strobe,
                    $urandom_range(0, 2),
                    $urandom_range(0, 2),
                    RESP_OKAY,
                    0
                );

                // Update expected value only for enabled bytes.

                for (byte_index = 0; byte_index < 4; byte_index = byte_index + 1) begin

                    if (strobe[byte_index]) begin
                        expected[reg_index][byte_index*8 +: 8] =
                            write_data[byte_index*8 +: 8];
                    end

                end

            end

            // Step 3: Verify all registers

            $display("\n[INFO] Verifying final register contents");

            for (i = 0; i < 16; i = i + 1) begin

                check_read(
                    i * 4,
                    expected[i],
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Randomized byte-strobe stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic randomized_reset_stress_test;

        integer i;
        integer reg_index;
        logic [31:0] write_data;
        logic [31:0] read_data;
        logic [1:0]  read_resp;

        begin
            $display("\nTEST 32: Randomized reset stress testing");

            // -------------------------------------------------
            // Step 1: Fill registers with random values
            // -------------------------------------------------

            $display("\n[INFO] Initializing registers with random values");

            for (i = 0; i < 16; i = i + 1) begin

                write_data = {$random, $random};

                check_write(
                    i * 4,
                    write_data,
                    4'b1111,
                    0, 0,
                    RESP_OKAY,
                    0
                );

            end

            // -------------------------------------------------
            // Step 2: Reset the DUT
            // -------------------------------------------------

            $display("\n[INFO] Applying reset");

            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;

            repeat (2) @(posedge ACLK);

            // -------------------------------------------------
            // Step 3: Verify interface returns to idle
            // -------------------------------------------------

            if (S_AXI_BVALID !== 1'b0 ||
                S_AXI_RVALID !== 1'b0 ||
                S_AXI_AWREADY !== 1'b1 ||
                S_AXI_WREADY !== 1'b1 ||
                S_AXI_ARREADY !== 1'b1) begin

                $display("[FAIL] Interface did not return to idle after reset");
                $fatal(1);

            end

            // -------------------------------------------------
            // Step 4: Verify all registers are cleared
            // -------------------------------------------------

            $display("\n[INFO] Checking register reset values");

            for (i = 0; i < 16; i = i + 1) begin

                read_transaction(
                    i * 4,
                    0,
                    read_data,
                    read_resp
                );

                if (read_resp !== RESP_OKAY || read_data !== 32'h00000000) begin

                    $display("[FAIL] Register reset mismatch at address %h", i * 4);
                    $display("Read data = %h, response = %b", read_data, read_resp);
                    $fatal(1);

                end

            end

            // -------------------------------------------------
            // Step 5: Verify transactions work after reset
            // -------------------------------------------------

            $display("\n[INFO] Checking post-reset write/read");

            reg_index = $urandom_range(0, 15);
            write_data = {$random, $random};

            check_write(
                reg_index * 4,
                write_data,
                4'b1111,
                0, 0,
                RESP_OKAY,
                0
            );

            check_read(
                reg_index * 4,
                write_data,
                RESP_OKAY,
                0
            );

            $display("\n[PASS] Randomized reset stress test completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic reset_during_pending_transactions_test;

        integer i;

        begin
            $display("\nTEST 33: Reset during pending transactions");

            // -------------------------------------------------
            // Scenario 1: AW accepted, W not accepted
            // -------------------------------------------------

            $display("\n[INFO] Reset with pending AW transaction");

            @(negedge ACLK);
            S_AXI_AWADDR  = 32'h00000004;
            S_AXI_AWVALID = 1'b1;
            S_AXI_WVALID  = 1'b0;

            do begin
                @(posedge ACLK);
            end while (S_AXI_AWREADY !== 1'b1);

                        @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;

            // Confirm AW was captured before reset.
            if (dut.u_write_ctrl.aw_captured !== 1'b1)
                $fatal(1, "[FAIL] AW was not captured before reset");

            if (dut.u_write_ctrl.awaddr_reg !== 32'h00000004)
                $fatal(1, "[FAIL] Captured AW address is incorrect");

            // Assert reset.
            ARESETn = 1'b0;

            // Check asynchronous clearing before the next rising edge.
            #1;

            if (dut.u_write_ctrl.aw_captured !== 1'b0)
                $fatal(1, "[FAIL] AW capture state was not asynchronously cleared");

            if (dut.u_write_ctrl.awaddr_reg !== 32'h00000000)
                $fatal(1, "[FAIL] AW address register was not asynchronously cleared");

            if (S_AXI_BVALID !== 1'b0)
                $fatal(1, "[FAIL] BVALID asserted after AW-only reset");

            $display("[PASS] AW-only captured transaction reset asynchronously");

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;

            repeat (2) @(posedge ACLK);

                        if (S_AXI_BVALID !== 1'b0) begin
                $display("[FAIL] BVALID remained asserted after reset");
                $fatal(1);
            end

            // -------------------------------------------------
            // Scenario 2: W accepted, AW not accepted
            // -------------------------------------------------

            $display("\n[INFO] Reset with pending W transaction");

            @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;
            S_AXI_WDATA   = 32'hDEADBEEF;
            S_AXI_WSTRB   = 4'b1010;
            S_AXI_WVALID  = 1'b1;

            // Wait until the W channel handshake occurs.
            do begin
                @(posedge ACLK);
            end while (S_AXI_WREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_WVALID = 1'b0;

            // Confirm W was captured before reset.
            if (dut.u_write_ctrl.w_captured !== 1'b1)
                $fatal(1, "[FAIL] W was not captured before reset");

            if (dut.u_write_ctrl.wdata_reg !== 32'hDEADBEEF)
                $fatal(1, "[FAIL] Captured WDATA is incorrect");

            if (dut.u_write_ctrl.wstrb_reg !== 4'b1010)
                $fatal(1, "[FAIL] Captured WSTRB is incorrect");

            if (dut.u_write_ctrl.aw_captured !== 1'b0)
                $fatal(1, "[FAIL] AW was unexpectedly captured");

            // Assert reset.
            ARESETn = 1'b0;

            // Check asynchronous clearing before the next rising edge.
            #1;

            if (dut.u_write_ctrl.w_captured !== 1'b0)
                $fatal(1, "[FAIL] W capture state was not asynchronously cleared");

            if (dut.u_write_ctrl.wdata_reg !== 32'h00000000)
                $fatal(1, "[FAIL] WDATA register was not asynchronously cleared");

            if (dut.u_write_ctrl.wstrb_reg !== 4'b0000)
                $fatal(1, "[FAIL] WSTRB register was not asynchronously cleared");

            if (S_AXI_BVALID !== 1'b0)
                $fatal(1, "[FAIL] BVALID asserted after W-only reset");

            $display("[PASS] W-only captured transaction reset asynchronously");

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;

            repeat (2) @(posedge ACLK);

            // -------------------------------------------------
            // Scenario 3: Pending write response
            // -------------------------------------------------

            $display("\n[INFO] Reset with pending B response");

            // Keep BREADY low so the response remains pending.
            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;

            // Send AW and W independently.
            send_aw(32'h00000008);
            send_w(32'h12345678, 4'b1111);

            // Wait until write response is generated.
            wait (S_AXI_BVALID === 1'b1);

            $display("[INFO] BVALID asserted, applying reset");

            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;

            repeat (2) @(posedge ACLK);

            if (S_AXI_BVALID !== 1'b0) begin
                $display("[FAIL] Pending B response was not cleared");
                $fatal(1);
            end

            S_AXI_BREADY = 1'b1;

            @(negedge ACLK);
            S_AXI_AWADDR  = 32'h0000000C;
            S_AXI_AWVALID = 1'b1;
            S_AXI_WDATA   = 32'hABCDEF01;
            S_AXI_WSTRB   = 4'b1111;
            S_AXI_WVALID  = 1'b1;
            S_AXI_BREADY  = 1'b0;

            do begin
                @(posedge ACLK);
            end while (!(S_AXI_AWREADY && S_AXI_WREADY));

            @(negedge ACLK);
            S_AXI_AWVALID = 1'b0;
            S_AXI_WVALID  = 1'b0;

            wait (S_AXI_BVALID === 1'b1);

            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;
            S_AXI_BREADY = 1'b1;

            repeat (2) @(posedge ACLK);

            if (S_AXI_BVALID !== 1'b0) begin
                $display("[FAIL] Pending B response was not cleared");
                $fatal(1);
            end

            // -------------------------------------------------
            // Scenario 3: Pending read response
            // -------------------------------------------------

            $display("\n[INFO] Reset with pending R response");

            @(negedge ACLK);
            S_AXI_ARADDR  = 32'h00000008;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b0;

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b0;

            repeat (3) @(posedge ACLK);

            @(negedge ACLK);
            ARESETn = 1'b1;

            // Restore interface controls
            S_AXI_RREADY = 1'b1;
            S_AXI_ARVALID = 1'b0;

            repeat (2) @(posedge ACLK);

            if (S_AXI_RVALID !== 1'b0) begin
                $display("[FAIL] Pending R response was not cleared");
                $fatal(1);
            end

            // -------------------------------------------------
            // Scenario 4: Verify all registers reset
            // -------------------------------------------------

            $display("\n[INFO] Verifying register reset values");

            for (i = 0; i < 16; i = i + 1) begin

                $display("[INFO] Reading register address %h", i * 4);

                check_read(
                    i * 4,
                    32'h00000000,
                    RESP_OKAY,
                    0
                );

            end

            $display("\n[PASS] Reset during pending transactions completed");

            test_count = test_count + 1;

        end

    endtask

    task automatic independent_aw_w_long_delay_test;
        begin
            $display("\nTEST 34: Independent AW/W channels with 50-cycle delay");

            // Scenario A: AW first, W delayed by 50 cycles
            check_write(
                'h08, 'hA1B2C3D4, 4'b1111,
                1'b1, 50, RESP_OKAY, 0
            );

            check_read('h08, 'hA1B2C3D4, RESP_OKAY, 0);

            // Scenario B: W first, AW delayed by 50 cycles
            check_write(
                'h0C, 'h5A6B7C8D, 4'b1111,
                1'b0, 50, RESP_OKAY, 0
            );

            check_read('h0C, 'h5A6B7C8D, RESP_OKAY, 0);

            $display("[PASS] TEST 34: Independent AW/W long-delay test");
        end
    endtask


    // =====================================================
    // TEST 35: Long-duration response backpressure
    // =====================================================
    task automatic long_duration_response_backpressure_test;

        integer i;

        logic [1:0]  held_bresp;
        logic [31:0] held_rdata;
        logic [1:0]  held_rresp;

        logic [31:0] expected_data;

        begin
            $display("\nTEST 35: 50-cycle response backpressure");

            expected_data = 32'hDEADBEEF;

            // -------------------------------------------------
            // PART 1: B-channel backpressure for 50 cycles
            // -------------------------------------------------

            $display("\n[INFO] Testing 50-cycle B-channel backpressure");

            @(negedge ACLK);
            S_AXI_BREADY = 1'b0;
            S_AXI_RREADY = 1'b0;

            send_aw(32'h00000010);
            send_w(expected_data, 4'b1111);

            wait (S_AXI_BVALID === 1'b1);

            held_bresp = S_AXI_BRESP;

            for (i = 0; i < 50; i = i + 1) begin
                @(posedge ACLK);

                if (S_AXI_BVALID !== 1'b1)
                    $fatal(1, "[FAIL] BVALID dropped during 50-cycle stall");

                if (S_AXI_BRESP !== held_bresp)
                    $fatal(1, "[FAIL] BRESP changed during 50-cycle stall");
            end

            if (held_bresp !== RESP_OKAY)
                $fatal(1, "[FAIL] Unexpected BRESP");

            @(negedge ACLK);
            S_AXI_BREADY = 1'b1;

            @(posedge ACLK);

            $display("[PASS] B-channel stable for 50 cycles");

            test_count = test_count + 1;

            // -------------------------------------------------
            // PART 2: R-channel backpressure for 50 cycles
            // -------------------------------------------------

            $display("\n[INFO] Testing 50-cycle R-channel backpressure");

            @(negedge ACLK);
            S_AXI_ARADDR  = 32'h00000010;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b0;

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            held_rdata = S_AXI_RDATA;
            held_rresp = S_AXI_RRESP;

            for (i = 0; i < 50; i = i + 1) begin
                @(posedge ACLK);

                if (S_AXI_RVALID !== 1'b1)
                    $fatal(1, "[FAIL] RVALID dropped during 50-cycle stall");

                if (S_AXI_RDATA !== held_rdata)
                    $fatal(1, "[FAIL] RDATA changed during 50-cycle stall");

                if (S_AXI_RRESP !== held_rresp)
                    $fatal(1, "[FAIL] RRESP changed during 50-cycle stall");
            end

            if (held_rresp !== RESP_OKAY)
                $fatal(1, "[FAIL] Unexpected RRESP");

            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            @(posedge ACLK);

            if (held_rdata !== expected_data)
                $fatal(1,
                    "[FAIL] Read data mismatch: expected=%h actual=%h",
                    expected_data, held_rdata
                );

            $display("[PASS] R-channel stable for 50 cycles");
            $display("[PASS] Read data verified: %h", held_rdata);

            test_count = test_count + 2;

            $display("[PASS] TEST 35: Long-duration response backpressure");

        end
    endtask


    // =====================================================
    // TEST 36: Read address channel backpressure
    // =====================================================
    task automatic read_address_backpressure_test;

        integer i;

        logic [31:0] first_rdata;
        logic [31:0] second_rdata;

        logic [1:0] first_rresp;
        logic [1:0] second_rresp;

        begin
            $display("\nTEST 36: Read address channel backpressure");

            // -------------------------------------------------
            // Step 1: Initialize two registers
            // -------------------------------------------------

            check_write(
                32'h00000014,
                32'h11223344,
                4'b1111,
                1'b1, 0, RESP_OKAY, 0
            );

            check_write(
                32'h00000018,
                32'hAABBCCDD,
                4'b1111,
                1'b1, 0, RESP_OKAY, 0
            );

            // -------------------------------------------------
            // Step 2: Issue first read request
            // -------------------------------------------------

            $display("\n[INFO] Issuing first read request");

            @(negedge ACLK);
            S_AXI_RREADY  = 1'b0;
            S_AXI_ARADDR  = 32'h00000014;
            S_AXI_ARVALID = 1'b1;

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            first_rdata = S_AXI_RDATA;
            first_rresp = S_AXI_RRESP;

            if (first_rdata !== 32'h11223344)
                $fatal(1, "[FAIL] First read data mismatch");

            // -------------------------------------------------
            // Step 3: Present second address while R is pending
            // -------------------------------------------------

            $display("\n[INFO] Presenting second address while first response is pending");

            @(negedge ACLK);
            S_AXI_ARADDR  = 32'h00000018;
            S_AXI_ARVALID = 1'b1;

            for (i = 0; i < 10; i = i + 1) begin
                @(posedge ACLK);

                if (S_AXI_ARREADY !== 1'b0)
                    $fatal(1, "[FAIL] ARREADY asserted while RVALID pending");

                if (S_AXI_ARVALID !== 1'b1)
                    $fatal(1, "[FAIL] ARVALID dropped during backpressure");

                if (S_AXI_ARADDR !== 32'h00000018)
                    $fatal(1, "[FAIL] ARADDR changed during backpressure");

                if (S_AXI_RVALID !== 1'b1)
                    $fatal(1, "[FAIL] First RVALID dropped unexpectedly");

                if (S_AXI_RDATA !== first_rdata)
                    $fatal(1, "[FAIL] First RDATA changed");

                if (S_AXI_RRESP !== first_rresp)
                    $fatal(1, "[FAIL] First RRESP changed");
            end

            $display("[PASS] Second AR request held stable for 10 cycles");

            // -------------------------------------------------
            // Step 4: Accept first response
            // -------------------------------------------------

            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            // Allow the response handshake and RTL update to complete.
            @(negedge ACLK);

            if (S_AXI_RVALID !== 1'b0)
                $fatal(1, "[FAIL] First read response did not complete");

            $display("[PASS] First read response completed");

            // -------------------------------------------------
            // Step 5: Accept second address
            // -------------------------------------------------

            do begin
                @(posedge ACLK);
            end while (S_AXI_ARREADY !== 1'b1);

            @(negedge ACLK);
            S_AXI_ARVALID = 1'b0;

            wait (S_AXI_RVALID === 1'b1);

            second_rdata = S_AXI_RDATA;
            second_rresp = S_AXI_RRESP;

            if (second_rdata !== 32'hAABBCCDD)
                $fatal(1,
                    "[FAIL] Second read data mismatch: expected=AABBCCDD actual=%h",
                    second_rdata
                );

            if (second_rresp !== RESP_OKAY)
                $fatal(1, "[FAIL] Unexpected second RRESP");

            if (first_rresp !== RESP_OKAY)
                $fatal(1, "[FAIL] Unexpected first RRESP");

            // Accept second response.
            @(posedge ACLK);

            // Restore default read control.
            @(negedge ACLK);
            S_AXI_RREADY = 1'b1;

            $display("[PASS] First read response completed");
            $display("[PASS] Second read address accepted");
            $display("[PASS] Second read data verified: %h", second_rdata);

            test_count = test_count + 2;

            $display("[PASS] TEST 36: Read address backpressure");

        end
    endtask

    task automatic reset_during_stalled_ar_test;

        integer i;

        logic [31:0] recovered_data;
        logic [1:0]  recovered_resp;

        begin

            $display("\nTEST 37: Reset during stalled AR request");

            // --------------------------------------------------
            // Step 1: Initialize register before reset
            // --------------------------------------------------

            check_write(
                32'h1C,
                32'hCAFEBABE,
                4'b1111,
                1'b1,
                0,
                RESP_OKAY,
                0
            );

            // --------------------------------------------------
            // Step 2: Issue first read request
            // Keep RREADY low so response remains pending
            // --------------------------------------------------

            @(negedge ACLK);

            S_AXI_ARADDR  = 32'h1C;
            S_AXI_ARVALID = 1'b1;
            S_AXI_RREADY  = 1'b0;

            @(posedge ACLK);
            @(negedge ACLK);

            S_AXI_ARVALID = 1'b0;

            // Wait for first read response
            wait (S_AXI_RVALID == 1'b1);

            // --------------------------------------------------
            // Step 3: Present second AR request while
            // first read response is pending
            // --------------------------------------------------

            @(negedge ACLK);

            S_AXI_ARADDR  = 32'h20;
            S_AXI_ARVALID = 1'b1;

            // --------------------------------------------------
            // Step 4: Verify second AR request is stalled
            // --------------------------------------------------

            for (i = 0; i < 5; i = i + 1) begin

                @(posedge ACLK);
                #1;

                if (S_AXI_ARREADY !== 1'b0) begin
                    $fatal(
                        1,
                        "[FAIL] ARREADY should remain LOW during pending R response"
                    );
                end

                if ((S_AXI_ARVALID !== 1'b1) ||
                    (S_AXI_ARADDR !== 32'h20)) begin

                    $fatal(
                        1,
                        "[FAIL] AR request changed while stalled"
                    );
                end

                if (S_AXI_RVALID !== 1'b1) begin
                    $fatal(
                        1,
                        "[FAIL] First read response was not held pending"
                    );
                end

            end

            $display("[PASS] Second AR request stalled correctly");

            // --------------------------------------------------
            // Step 5: Assert reset while second AR is stalled
            // --------------------------------------------------

            @(negedge ACLK);

            ARESETn = 1'b0;

            // Cancel the stalled request
            S_AXI_ARVALID = 1'b0;
            S_AXI_ARADDR  = '0;

            // Keep read response unaccepted
            S_AXI_RREADY = 1'b0;

                        // --------------------------------------------------
            // Step 5A: Verify asynchronous reset before clock edge
            // --------------------------------------------------

            #1;

            if (S_AXI_RVALID !== 1'b0) begin
                $fatal(1,
                    "[FAIL] RVALID was not asynchronously cleared");
            end

            if (S_AXI_RDATA !== 32'h00000000) begin
                $fatal(1,
                    "[FAIL] RDATA was not asynchronously cleared");
            end

            if (S_AXI_RRESP !== RESP_OKAY) begin
                $fatal(1,
                    "[FAIL] RRESP was not asynchronously reset");
            end

            for (i = 0; i < NUM_REGS; i = i + 1) begin
                if (dut.u_register_bank.registers[i] !== 32'h00000000) begin
                    $fatal(1,
                        "[FAIL] Register %0d was not asynchronously reset",
                        i);
                end
            end

            $display("[PASS] Read interface and register bank reset asynchronously");

            repeat (3) begin
                @(posedge ACLK);
            end

            @(negedge ACLK);

            // --------------------------------------------------
            // Step 6: Verify pending response cleared by reset
            // --------------------------------------------------

            if (S_AXI_RVALID !== 1'b0) begin
                $fatal(
                    1,
                    "[FAIL] RVALID was not cleared by reset"
                );
            end

            $display("[PASS] Pending read response cleared by reset");

            // --------------------------------------------------
            // Step 7: Release reset
            // --------------------------------------------------

            ARESETn = 1'b1;

            repeat (2) begin
                @(posedge ACLK);
            end

            @(negedge ACLK);

            if (S_AXI_RVALID !== 1'b0) begin
                $fatal(
                    1,
                    "[FAIL] Unexpected RVALID after reset release"
                );
            end

            $display("[PASS] Read interface recovered after reset");

            // --------------------------------------------------
            // Step 8: Reinitialize register after reset
            // Reset clears the register bank.
            // --------------------------------------------------

            check_write(
                32'h1C,
                32'hCAFEBABE,
                4'b1111,
                1'b1,
                0,
                RESP_OKAY,
                0
            );

            // --------------------------------------------------
            // Step 9: Perform fresh read after reset recovery
            // --------------------------------------------------

            S_AXI_RREADY = 1'b1;

            read_transaction(
                32'h1C,
                0,
                recovered_data,
                recovered_resp
            );

            // --------------------------------------------------
            // Step 10: Verify recovered read data
            // --------------------------------------------------

            if (recovered_data == 32'hCAFEBABE) begin

                $display(
                    "[PASS] Recovery read data verified: %08h",
                    recovered_data
                );

            end
            else begin

                $fatal(
                    1,
                    "[FAIL] Recovery read data mismatch: expected=CAFEBABE actual=%08h",
                    recovered_data
                );

            end

            // --------------------------------------------------
            // Step 11: Verify read response
            // --------------------------------------------------

            if (recovered_resp == RESP_OKAY) begin

                $display("[PASS] Recovery read response verified");

            end
            else begin

                $fatal(
                    1,
                    "[FAIL] Recovery read response mismatch: %b",
                    recovered_resp
                );

            end

            test_count = test_count + 2;

            $display("[PASS] TEST 37: Reset during stalled AR request");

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
        // TEST 10: Simultaneous independent read and write
        // =====================================================
        $display("\nTEST 10: Simultaneous independent read/write");

        fork
            begin
                // Read register 0x14.
                // Hold RREADY low for 3 cycles.
                read_transaction(
                    'h14,
                    3,
                    concurrent_read_data,
                    concurrent_read_resp
                );
            end

            begin
                // Write register 0x18.
                // AW arrives before W.
                // Hold BREADY low for 3 cycles.
                write_transaction(
                    'h18,
                    'hCAFEBABE,
                    4'b1111,
                    1'b1,
                    0,
                    3,
                    concurrent_write_resp
                );
            end
        join

        // Check read result.
        if (concurrent_read_data !== 32'h00000000)
            $fatal(1, "Concurrent read data mismatch: got %h",
                concurrent_read_data);

        if (concurrent_read_resp !== RESP_OKAY)
            $fatal(1, "Concurrent read response error");

        test_count = test_count + 1;

        $display("[PASS] Concurrent read: data=%h response=%b",
                concurrent_read_data, concurrent_read_resp);

        // Check write result.
        if (concurrent_write_resp !== RESP_OKAY)
            $fatal(1, "Concurrent write response error");

        test_count = test_count + 1;

        $display("[PASS] Concurrent write: response=%b",
                concurrent_write_resp);

        // Verify write was committed.
        check_read('h18, 'hCAFEBABE, RESP_OKAY, 0);


        // =====================================================
        // TEST 11: Back-to-back write transactions
        // =====================================================
        $display("\nTEST 11: Back-to-back writes");

        check_write(
            'h1C, 'h11111111, 4'b1111,
            1'b1, 0, RESP_OKAY, 0
        );

        check_write(
            'h20, 'h22222222, 4'b1111,
            1'b0, 0, RESP_OKAY, 0
        );

        check_write(
            'h24, 'h33333333, 4'b1111,
            1'b1, 0, RESP_OKAY, 0
        );

        // Verify all three writes.
        check_read('h1C, 'h11111111, RESP_OKAY, 0);
        check_read('h20, 'h22222222, RESP_OKAY, 0);
        check_read('h24, 'h33333333, RESP_OKAY, 0);


        // =====================================================
        // TEST 12: Back-to-back read transactions
        // =====================================================
        $display("\nTEST 12: Back-to-back reads");

        check_read('h1C, 'h11111111, RESP_OKAY, 0);
        check_read('h20, 'h22222222, RESP_OKAY, 0);
        check_read('h24, 'h33333333, RESP_OKAY, 0);

        randomized_write_test();
        randomized_response_backpressure_test();
        zero_strobe_write_test();
        reset_pending_transaction_test();
        protocol_stability_test();
        address_decode_isolation_test();
        byte_strobe_combinations_test();
        randomized_byte_strobe_test();
        randomized_address_test();
        invalid_address_stress_test();
        randomized_read_write_stress_test();
        simultaneous_read_write_stress_test();
        randomized_concurrent_read_write_test();
        randomized_concurrent_backpressure_test();
        maximum_backpressure_stress_test();
        randomized_invalid_address_test();
        randomized_read_write_test();
        randomized_simultaneous_read_write_test();
        randomized_byte_strobe_stress_test();
        randomized_reset_stress_test();
        reset_during_pending_transactions_test();
        independent_aw_w_long_delay_test();
        long_duration_response_backpressure_test();
        read_address_backpressure_test();
        reset_during_stalled_ar_test();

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
