
`include "tb_systemverilog/agents/axi_interface.sv"

module tb_protocol_checker;

    logic ACLK;
    axi_interface axi_if(ACLK);

    integer test_id;

    // Clock generation
    initial begin
        ACLK = 0;
        forever #5 ACLK = ~ACLK;
    end

    // Initialize interface
    initial begin

        axi_if.ARESETn = 0;

        axi_if.AWVALID = 0;
        axi_if.AWREADY = 0;
        axi_if.AWADDR  = 0;

        axi_if.WVALID = 0;
        axi_if.WREADY = 0;
        axi_if.WDATA  = 0;
        axi_if.WSTRB  = 0;

        axi_if.BVALID = 0;
        axi_if.BREADY = 0;
        axi_if.BRESP  = 0;

        axi_if.ARVALID = 0;
        axi_if.ARREADY = 0;
        axi_if.ARADDR  = 0;

        axi_if.RVALID = 0;
        axi_if.RREADY = 0;
        axi_if.RDATA  = 0;
        axi_if.RRESP  = 0;

        // Hold reset for two cycles
        repeat (2) @(negedge ACLK);

        // Release reset
        axi_if.ARESETn = 1;

        @(negedge ACLK);

        // Select test using integer plusarg
        if (!$value$plusargs("TEST=%d", test_id)) begin
            $display("[ERROR] Use +TEST=<1-7>");
            $finish;
        end

        case (test_id)

            1: begin
                $display("[TEST] Unknown AWADDR");
                axi_if.AWVALID = 1;
                axi_if.AWADDR = 32'hxxxx_xxxx;
            end

            2: begin
                $display("[TEST] Unknown AWVALID");
                axi_if.AWVALID = 1'bx;
            end

            3: begin
                $display("[TEST] Unknown WDATA");
                axi_if.WVALID = 1;
                axi_if.WDATA = 32'hxxxx_xxxx;
            end

            4: begin
                $display("[TEST] Unknown WSTRB");
                axi_if.WVALID = 1;
                axi_if.WSTRB = 4'bxxxx;
            end

            5: begin
                $display("[TEST] Unknown BRESP");
                axi_if.BVALID = 1;
                axi_if.BRESP = 2'bxx;
            end

            6: begin
                $display("[TEST] Unknown ARADDR");
                axi_if.ARVALID = 1;
                axi_if.ARADDR = 32'hxxxx_xxxx;
            end

            7: begin
                $display("[TEST] Unknown RDATA/RRESP");
                axi_if.RVALID = 1;
                axi_if.RDATA = 32'hxxxx_xxxx;
            end

            // Test 8: Unknown RRESP
            8: begin
                $display("[TEST] Unknown RRESP");
                axi_if.RVALID = 1;
                axi_if.RDATA  = 32'h12345678;
                axi_if.RRESP  = 2'bxx;
            end

            // Test 9: Unknown WREADY
            9: begin
                $display("[TEST] Unknown WREADY");
                axi_if.WREADY = 1'bx;
            end

            // Test 10: Unknown ARESETn
            10: begin
                $display("[TEST] Unknown ARESETn");
                axi_if.ARESETn = 1'bx;
            end

            // Test 11: AWADDR changes while stalled
            11: begin
                $display("[TEST] AWADDR changes during backpressure");
                axi_if.AWVALID = 1;
                axi_if.AWREADY = 0;
                axi_if.AWADDR  = 32'h00000010;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.AWADDR = 32'h00000020;
            end

            // Test 12: AWVALID drops while stalled
            12: begin
                $display("[TEST] AWVALID drops during backpressure");
                axi_if.AWVALID = 1;
                axi_if.AWREADY = 0;
                axi_if.AWADDR  = 32'h00000010;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.AWVALID = 0;
            end

            // Test 13: WDATA changes while stalled
            13: begin
                $display("[TEST] WDATA changes during backpressure");
                axi_if.WVALID = 1;
                axi_if.WREADY = 0;
                axi_if.WDATA  = 32'h11112222;
                axi_if.WSTRB  = 4'hF;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.WDATA = 32'h33334444;
            end

            // Test 14: WVALID drops while stalled
            14: begin
                $display("[TEST] WVALID drops during backpressure");
                axi_if.WVALID = 1;
                axi_if.WREADY = 0;
                axi_if.WDATA  = 32'h11112222;
                axi_if.WSTRB  = 4'hF;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.WVALID = 0;
            end

            // Test 15: BRESP changes while stalled
            15: begin
                $display("[TEST] BRESP changes during backpressure");
                axi_if.BVALID = 1;
                axi_if.BREADY = 0;
                axi_if.BRESP  = 2'b00;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.BRESP = 2'b10;
            end

            // Test 16: BVALID drops while stalled
            16: begin
                $display("[TEST] BVALID drops during backpressure");
                axi_if.BVALID = 1;
                axi_if.BREADY = 0;
                axi_if.BRESP  = 2'b00;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.BVALID = 0;
            end

            // Test 17: ARADDR changes while stalled
            17: begin
                $display("[TEST] ARADDR changes during backpressure");
                axi_if.ARVALID = 1;
                axi_if.ARREADY = 0;
                axi_if.ARADDR  = 32'h00000010;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.ARADDR = 32'h00000020;
            end

            // Test 18: ARVALID drops while stalled
            18: begin
                $display("[TEST] ARVALID drops during backpressure");
                axi_if.ARVALID = 1;
                axi_if.ARREADY = 0;
                axi_if.ARADDR  = 32'h00000010;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.ARVALID = 0;
            end

            // Test 19: RDATA changes while stalled
            19: begin
                $display("[TEST] RDATA changes during backpressure");
                axi_if.RVALID = 1;
                axi_if.RREADY = 0;
                axi_if.RDATA  = 32'h11112222;
                axi_if.RRESP  = 2'b00;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.RDATA = 32'h33334444;
            end

            // Test 20: RVALID drops while stalled
            20: begin
                $display("[TEST] RVALID drops during backpressure");
                axi_if.RVALID = 1;
                axi_if.RREADY = 0;
                axi_if.RDATA  = 32'h11112222;
                axi_if.RRESP  = 2'b00;

                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.RVALID = 0;
            end

            // Test 21: AW channel remains stable while stalled
            21: begin
                $display("[TEST] AW channel stable during backpressure");
                axi_if.AWVALID = 1;
                axi_if.AWREADY = 0;
                axi_if.AWADDR  = 32'h00000010;

                repeat (3) @(posedge ACLK);

                @(negedge ACLK);
                axi_if.AWREADY = 1;
                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.AWVALID = 0;
            end

            // Test 22: W channel remains stable while stalled
            22: begin
                $display("[TEST] W channel stable during backpressure");
                axi_if.WVALID = 1;
                axi_if.WREADY = 0;
                axi_if.WDATA  = 32'h12345678;
                axi_if.WSTRB  = 4'hF;

                repeat (3) @(posedge ACLK);

                @(negedge ACLK);
                axi_if.WREADY = 1;
                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.WVALID = 0;
            end

            // Test 23: B channel remains stable while stalled
            23: begin
                $display("[TEST] B channel stable during backpressure");
                axi_if.BVALID = 1;
                axi_if.BREADY = 0;
                axi_if.BRESP  = 2'b00;

                repeat (3) @(posedge ACLK);

                @(negedge ACLK);
                axi_if.BREADY = 1;
                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.BVALID = 0;
            end

            // Test 24: AR channel remains stable while stalled
            24: begin
                $display("[TEST] AR channel stable during backpressure");
                axi_if.ARVALID = 1;
                axi_if.ARREADY = 0;
                axi_if.ARADDR  = 32'h00000020;

                repeat (3) @(posedge ACLK);

                @(negedge ACLK);
                axi_if.ARREADY = 1;
                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.ARVALID = 0;
            end

            // Test 25: R channel remains stable while stalled
            25: begin
                $display("[TEST] R channel stable during backpressure");
                axi_if.RVALID = 1;
                axi_if.RREADY = 0;
                axi_if.RDATA  = 32'hABCDEF01;
                axi_if.RRESP  = 2'b00;

                repeat (3) @(posedge ACLK);

                @(negedge ACLK);
                axi_if.RREADY = 1;
                @(posedge ACLK);
                @(negedge ACLK);
                axi_if.RVALID = 0;
            end

            default: begin
                $display("[ERROR] Invalid test ID: %0d", test_id);
                $finish;
            end

        endcase

        @(posedge ACLK);
        #1;

        if (test_id >= 21 && test_id <= 25)
            $display("[PASS] Legal backpressure handled without protocol error");
        else
            $display("[FAIL] Checker did not detect test ID %0d", test_id);

        $finish;

    end

endmodule
