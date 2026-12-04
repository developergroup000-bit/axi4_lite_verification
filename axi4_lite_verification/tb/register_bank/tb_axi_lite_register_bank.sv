
`timescale 1ns/1ps

module tb_axi_lite_register_bank;

    // Parameters
    localparam int ADDR_WIDTH = 32;
    localparam int DATA_WIDTH = 32;
    localparam int NUM_REGS   = 16;

    // Clock and reset
    logic clk;
    logic resetn;

    // Write interface
    logic                      wr_en;
    logic [ADDR_WIDTH-1:0]     wr_addr;
    logic [DATA_WIDTH-1:0]     wr_data;
    logic [(DATA_WIDTH/8)-1:0] wr_strb;
    logic                      wr_addr_valid;

    // Read interface
    logic [ADDR_WIDTH-1:0] rd_addr;
    logic [DATA_WIDTH-1:0] rd_data;
    logic                      rd_addr_valid;

    // DUT
    axi_lite_register_bank #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .NUM_REGS   (NUM_REGS)
    ) dut (
        .clk           (clk),
        .resetn        (resetn),

        .wr_en         (wr_en),
        .wr_addr       (wr_addr),
        .wr_data       (wr_data),
        .wr_strb       (wr_strb),
        .wr_addr_valid (wr_addr_valid),

        .rd_addr       (rd_addr),
        .rd_data       (rd_data),
        .rd_addr_valid (rd_addr_valid)
    );

    // Clock generation: 10 ns period
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Check read data and address validity
    task automatic check_read(
        input logic [ADDR_WIDTH-1:0] address,
        input logic [DATA_WIDTH-1:0] expected_data,
        input logic                  expected_valid
    );
        begin
            rd_addr = address;
            #1;

            if (rd_addr_valid !== expected_valid) begin
                $fatal(1,
                    "READ VALID ERROR: addr=%h expected=%b actual=%b",
                    address, expected_valid, rd_addr_valid);
            end

            if (rd_data !== expected_data) begin
                $fatal(1,
                    "READ DATA ERROR: addr=%h expected=%h actual=%h",
                    address, expected_data, rd_data);
            end

            $display(
                "READ PASS: addr=%h data=%h valid=%b",
                address, rd_data, rd_addr_valid
            );
        end
    endtask

    // Perform a write transaction
    task automatic write_reg(
        input logic [ADDR_WIDTH-1:0] address,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strobe
    );
        begin
            @(negedge clk);
            wr_addr = address;
            wr_data = data;
            wr_strb = strobe;
            wr_en   = 1'b1;

            #1;

            if (wr_addr_valid !== 1'b1) begin
                $fatal(1,
                    "WRITE ADDRESS ERROR: addr=%h should be valid",
                    address);
            end

            @(posedge clk);
            #1;

            @(negedge clk);
            wr_en = 1'b0;

            $display(
                "WRITE PASS: addr=%h data=%h strobe=%b",
                address, data, strobe
            );
        end
    endtask

    // Test sequence
    initial begin

        // Initialize inputs
        resetn  = 1'b0;
        wr_en   = 1'b0;
        wr_addr = '0;
        wr_data = '0;
        wr_strb = '0;
        rd_addr = '0;

        $display("\n================================");
        $display(" AXI-Lite Register Bank Test");
        $display("================================\n");

        // Apply reset
        repeat (2) @(posedge clk);
        #1;
        resetn = 1'b1;

        // Check reset values
        check_read(32'h0000_0000, 32'h0000_0000, 1'b1);
        check_read(32'h0000_0004, 32'h0000_0000, 1'b1);
        check_read(32'h0000_003C, 32'h0000_0000, 1'b1);

        $display("\nTEST 1: Full-word write");

        write_reg(32'h0000_0000, 32'hAABB_CCDD, 4'b1111);
        check_read(32'h0000_0000, 32'hAABB_CCDD, 1'b1);

        $display("\nTEST 2: Individual byte writes");

        // Update byte lane 0 only
        write_reg(32'h0000_0000, 32'h0000_0011, 4'b0001);
        check_read(32'h0000_0000, 32'hAABB_CC11, 1'b1);

        // Update byte lane 1 only
        write_reg(32'h0000_0000, 32'h0000_2200, 4'b0010);
        check_read(32'h0000_0000, 32'hAABB_2211, 1'b1);

        // Update byte lane 2 only
        write_reg(32'h0000_0000, 32'h0033_0000, 4'b0100);
        check_read(32'h0000_0000, 32'hAA33_2211, 1'b1);

        // Update byte lane 3 only
        write_reg(32'h0000_0000, 32'h4400_0000, 4'b1000);
        check_read(32'h0000_0000, 32'h4433_2211, 1'b1);

        $display("\nTEST 3: Invalid and unaligned addresses");

        // Out-of-range address
        rd_addr = 32'h0000_0040;
        #1;
        if (rd_addr_valid !== 1'b0 || rd_data !== 32'h0)
            $fatal(1, "Invalid read address was not rejected");

        // Unaligned address
        rd_addr = 32'h0000_0001;
        #1;
        if (rd_addr_valid !== 1'b0 || rd_data !== 32'h0)
            $fatal(1, "Unaligned read address was not rejected");

        // Invalid writes must not modify a valid register
        @(negedge clk);
        wr_addr = 32'h0000_0040;
        wr_data = 32'hFFFF_FFFF;
        wr_strb = 4'b1111;
        wr_en   = 1'b1;
        #1;

        if (wr_addr_valid !== 1'b0)
            $fatal(1, "Out-of-range write address was accepted");

        @(posedge clk);
        #1;
        @(negedge clk);
        wr_en = 1'b0;

        // Check that the earlier valid register is unchanged
        check_read(32'h0000_0000, 32'h4433_2211, 1'b1);

        // Unaligned write must also be rejected
        @(negedge clk);
        wr_addr = 32'h0000_0001;
        wr_data = 32'hFFFF_FFFF;
        wr_strb = 4'b1111;
        wr_en   = 1'b1;
        #1;

        if (wr_addr_valid !== 1'b0)
            $fatal(1, "Unaligned write address was accepted");

        @(posedge clk);
        #1;
        @(negedge clk);
        wr_en = 1'b0;

        check_read(32'h0000_0000, 32'h4433_2211, 1'b1);

        $display("\nTEST 4: Simultaneous read and write");

        // Read and write the same register in the same cycle.
        // Before the active edge, read data must show the old value.
        @(negedge clk);
        rd_addr = 32'h0000_0000;
        wr_addr = 32'h0000_0000;
        wr_data = 32'h1234_5678;
        wr_strb = 4'b1111;
        wr_en   = 1'b1;

        #1;
        if (rd_addr_valid !== 1'b1 ||
            rd_data !== 32'h4433_2211)
            $fatal(1, "Simultaneous read did not see the old value");

        // The write takes effect at this active clock edge
        @(posedge clk);
        #1;

        // After the edge, the combinational read output reflects new data
        if (rd_data !== 32'h1234_5678)
            $fatal(1, "Simultaneous write did not update the register");

        @(negedge clk);
        wr_en = 1'b0;

        $display("SIMULTANEOUS READ/WRITE PASS");

        // Final check
        check_read(32'h0000_0000, 32'h1234_5678, 1'b1);

        $display("\n================================");
        $display(" ALL REGISTER BANK TESTS PASSED");
        $display("================================\n");

        $finish;
    end

endmodule
