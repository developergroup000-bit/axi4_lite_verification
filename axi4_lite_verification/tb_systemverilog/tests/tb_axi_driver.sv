`include "tb_systemverilog/agents/axi_interface.sv"
`include "tb_systemverilog/tests/axi_write_test.sv"
`include "tb_systemverilog/tests/axi_read_test.sv"
`include "tb_systemverilog/tests/axi_sequence_test.sv"
`include "tb_systemverilog/tests/axi_random_test.sv"
`include "tb_systemverilog/tests/axi_strobe_test.sv"
`include "tb_systemverilog/tests/axi_backpressure_test.sv"
`include "tb_systemverilog/tests/axi_reset_test.sv"
`include "tb_systemverilog/tests/axi_random_backpressure_test.sv"
`include "tb_systemverilog/tests/axi_boundary_test.sv"
`include "tb_systemverilog/tests/axi_random_strobe_test.sv"
`include "tb_systemverilog/tests/axi_concurrent_test.sv"
`include "tb_systemverilog/tests/axi_concurrent_reset_test.sv"
`include "tb_systemverilog/tests/axi_write_channel_order_test.sv"
`include "tb_systemverilog/tests/axi_write_stress_test.sv"
`include "tb_systemverilog/tests/axi_random_stress_test.sv"
`include "tb_systemverilog/tests/axi_backpressure_stress_test.sv"
`include "tb_systemverilog/tests/axi_reset_stress_test.sv"
`include "tb_systemverilog/tests/axi_random_strobe_stress_test.sv"
`include "tb_systemverilog/tests/axi_concurrent_stress_test.sv"

module tb_axi_driver;

    logic ACLK;

    axi_interface axi_if(ACLK);

    axi_base_test test;
    axi_write_test write_test;
    axi_read_test read_test;
    axi_transaction write_tr;
    axi_transaction read_tr;
    axi_sequence_test sequence_test;
    axi_random_test random_test;
    axi_strobe_test strobe_test;

    // Behavioral slave register model
    logic [31:0] slave_mem [0:15];

    logic aw_captured;
    logic w_captured;

    logic [31:0] saved_awaddr;
    logic [31:0] saved_wdata;
    logic [3:0]  saved_wstrb;

    string test_name;
    bit plusarg_found;
    //==================================================
    // Clock Generation
    //==================================================

    initial begin
        ACLK = 0;
        forever #5 ACLK = ~ACLK;
    end

    //==================================================
    // Behavioral AXI Slave Model
    //==================================================

    always @(posedge ACLK) begin

        if (axi_if.ARESETn === 1'b0) begin

            axi_if.AWREADY <= 1;
            axi_if.WREADY  <= 1;
            axi_if.ARREADY <= 1;

            axi_if.BVALID <= 0;
            axi_if.BRESP  <= 0;

            axi_if.RVALID <= 0;
            axi_if.RDATA  <= 0;
            axi_if.RRESP  <= 0;

            aw_captured <= 0;
            w_captured  <= 0;

            saved_awaddr <= 0;
            saved_wdata  <= 0;
            saved_wstrb  <= 0;

            for (int i = 0; i < 16; i++)
                slave_mem[i] <= 0;

        end
        else begin

            // Capture write address
            if (axi_if.AWVALID && axi_if.AWREADY) begin

                saved_awaddr <= axi_if.AWADDR;
                aw_captured <= 1;

            end

            // Capture write data
            if (axi_if.WVALID && axi_if.WREADY) begin

                saved_wdata <= axi_if.WDATA;
                saved_wstrb <= axi_if.WSTRB;
                w_captured <= 1;

            end

            // Process write after both channels are accepted
            if (aw_captured && w_captured &&
                !axi_if.BVALID) begin

                if (saved_awaddr <= 32'h0000003C &&
                    saved_awaddr[1:0] == 2'b00) begin

                    for (int lane = 0; lane < 4; lane++) begin

                        if (saved_wstrb[lane]) begin

                            slave_mem[saved_awaddr[5:2]]
                                [lane*8 +: 8]
                                <= saved_wdata[lane*8 +: 8];

                        end

                    end

                    axi_if.BRESP <= 2'b00;

                end
                else begin

                    axi_if.BRESP <= 2'b10;

                end

                axi_if.BVALID <= 1;

                aw_captured <= 0;
                w_captured  <= 0;

            end

            // Complete write response
            if (axi_if.BVALID && axi_if.BREADY)
                axi_if.BVALID <= 0;

            // Process read address
            if (axi_if.ARVALID && axi_if.ARREADY &&
                !axi_if.RVALID) begin

                if (axi_if.ARADDR <= 32'h0000003C &&
                    axi_if.ARADDR[1:0] == 2'b00) begin

                    axi_if.RDATA <= slave_mem[axi_if.ARADDR[5:2]];
                    axi_if.RRESP <= 2'b00;

                end
                else begin

                    axi_if.RDATA <= 32'h00000000;
                    axi_if.RRESP <= 2'b10;

                end

                axi_if.RVALID <= 1;

            end

            // Complete read response
            if (axi_if.RVALID && axi_if.RREADY)
                axi_if.RVALID <= 0;

        end

    end

    //==================================================
    // Main Test
    //==================================================

    initial begin

        // Default test
        test_name = "WRITE";

        // Read runtime argument
        plusarg_found = $value$plusargs("TEST=%s", test_name);

        if (!plusarg_found)
            $display("[INFO] No test selected. Running default WRITE test.");

        $display("----------------------------------------");
        $display("SELECTED TEST: %s", test_name);
        $display("----------------------------------------");

        // Select test dynamically
        if (test_name == "WRITE") begin

            write_test = new(axi_if);
            test = write_test;

        end
        else if (test_name == "READ") begin

            read_test = new(axi_if);
            test = read_test;

        end

        else if (test_name == "SEQUENCE") begin

            sequence_test = new(axi_if);
            test = sequence_test;

        end

        else if (test_name == "RANDOM") begin

            random_test = new(axi_if);
            test = random_test;

        end

        else if (test_name == "STROBE") begin

            strobe_test = new(axi_if);
            test = strobe_test;

        end

        else if (test_name == "BACKPRESSURE") begin

            axi_backpressure_test backpressure_test;

            backpressure_test = new(axi_if);
            test = backpressure_test;

        end

        else if (test_name == "RESET") begin

            axi_reset_test reset_test;

            reset_test = new(axi_if);
            test = reset_test;

        end

        else if (test_name == "RANDOM_BACKPRESSURE") begin

            axi_random_backpressure_test random_backpressure_test;

            random_backpressure_test = new(axi_if);
            test = random_backpressure_test;

        end

        else if (test_name == "BOUNDARY") begin

            axi_boundary_test boundary_test;

            boundary_test = new(axi_if);
            test = boundary_test;

        end

        else if (test_name == "RANDOM_STROBE") begin

            axi_random_strobe_test random_strobe_test;

            random_strobe_test = new(axi_if);
            test = random_strobe_test;

        end

        else if (test_name == "CONCURRENT") begin

            axi_concurrent_test concurrent_test;

            concurrent_test = new(axi_if);
            test = concurrent_test;

        end

        else if (test_name == "CONCURRENT_RESET") begin

            axi_concurrent_reset_test concurrent_reset_test;

            concurrent_reset_test = new(axi_if);
            test = concurrent_reset_test;

        end

        else if (test_name == "CHANNEL_ORDER") begin

            axi_write_channel_order_test channel_order_test;

            channel_order_test = new(axi_if);
            test = channel_order_test;

        end

        else if (test_name == "WRITE_STRESS") begin
            axi_write_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else if (test_name == "RANDOM_STRESS") begin
            axi_random_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else if (test_name == "BACKPRESSURE_STRESS") begin
            axi_backpressure_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else if (test_name == "RESET_STRESS") begin
            axi_reset_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else if (test_name == "RANDOM_STROBE_STRESS") begin
            axi_random_strobe_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else if (test_name == "CONCURRENT_STRESS") begin
            axi_concurrent_stress_test stress_test;
            stress_test = new(axi_if);
            test = stress_test;
        end

        else begin

            $fatal(1, "[ERROR] Invalid test name: %s", test_name);

        end

        // Execute selected test through base-class handle
        test.run();

        $finish;

    end

endmodule
