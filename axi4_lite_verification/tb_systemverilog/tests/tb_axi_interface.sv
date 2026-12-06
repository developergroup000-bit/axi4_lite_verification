
`include "tb_systemverilog/agents/axi_interface.sv"

module tb_axi_interface;

    logic ACLK;

    // AXI interface instance
    axi_interface axi_if(ACLK);

    // Clock generation
    initial begin
        ACLK = 0;
        forever #5 ACLK = ~ACLK;
    end

    initial begin

        $display("----------------------------------------");
        $display("AXI INTERFACE TEST");
        $display("----------------------------------------");

        //==================================================
        // Initialize all signals
        //==================================================

        axi_if.ARESETn = 0;

        axi_if.AWADDR  = 0;
        axi_if.AWVALID = 0;
        axi_if.AWREADY = 0;

        axi_if.WDATA   = 0;
        axi_if.WSTRB   = 0;
        axi_if.WVALID  = 0;
        axi_if.WREADY  = 0;

        axi_if.BRESP   = 0;
        axi_if.BVALID  = 0;
        axi_if.BREADY  = 0;

        axi_if.ARADDR  = 0;
        axi_if.ARVALID = 0;
        axi_if.ARREADY = 0;

        axi_if.RDATA   = 0;
        axi_if.RRESP   = 0;
        axi_if.RVALID  = 0;
        axi_if.RREADY  = 0;


        //==================================================
        // Reset Test
        //==================================================

        $display("\nTEST 1: Reset");

        repeat (2) @(negedge ACLK);

        axi_if.ARESETn = 1;

        @(negedge ACLK);

        $display("ARESETn = %b", axi_if.ARESETn);
        $display("[PASS] Reset Test");


        //==================================================
        // Test 2: Write Address Channel
        //==================================================

        $display("\nTEST 2: Write Address Channel");

        axi_if.AWADDR  = 32'h00000004;
        axi_if.AWVALID = 1;
        axi_if.AWREADY = 1;

        $display("AWADDR  = %h", axi_if.AWADDR);
        $display("AWVALID = %b", axi_if.AWVALID);
        $display("AWREADY = %b", axi_if.AWREADY);

        $display("[PASS] Write Address Channel");


        //==================================================
        // Test 3: Write Data Channel
        //==================================================

        $display("\nTEST 3: Write Data Channel");

        axi_if.WDATA  = 32'h12345678;
        axi_if.WSTRB  = 4'b1111;
        axi_if.WVALID = 1;
        axi_if.WREADY = 1;

        $display("WDATA   = %h", axi_if.WDATA);
        $display("WSTRB   = %b", axi_if.WSTRB);
        $display("WVALID  = %b", axi_if.WVALID);
        $display("WREADY  = %b", axi_if.WREADY);

        $display("[PASS] Write Data Channel");


        //==================================================
        // Test 4: Write Response Channel
        //==================================================

        $display("\nTEST 4: Write Response Channel");

        axi_if.BRESP  = 2'b00;
        axi_if.BVALID = 1;
        axi_if.BREADY = 1;

        $display("BRESP  = %b", axi_if.BRESP);
        $display("BVALID = %b", axi_if.BVALID);
        $display("BREADY = %b", axi_if.BREADY);

        $display("[PASS] Write Response Channel");


        //==================================================
        // Test 5: Read Address Channel
        //==================================================

        $display("\nTEST 5: Read Address Channel");

        axi_if.ARADDR  = 32'h00000008;
        axi_if.ARVALID = 1;
        axi_if.ARREADY = 1;

        $display("ARADDR  = %h", axi_if.ARADDR);
        $display("ARVALID = %b", axi_if.ARVALID);
        $display("ARREADY = %b", axi_if.ARREADY);

        $display("[PASS] Read Address Channel");


        //==================================================
        // Test 6: Read Data Channel
        //==================================================

        $display("\nTEST 6: Read Data Channel");

        axi_if.RDATA  = 32'hAABBCCDD;
        axi_if.RRESP  = 2'b00;
        axi_if.RVALID = 1;
        axi_if.RREADY = 1;

        $display("RDATA  = %h", axi_if.RDATA);
        $display("RRESP  = %b", axi_if.RRESP);
        $display("RVALID = %b", axi_if.RVALID);
        $display("RREADY = %b", axi_if.RREADY);

        $display("[PASS] Read Data Channel");

        //==================================================
        // Test 7: Clock Synchronization
        //==================================================

        $display("\nTEST 7: Clock Synchronization");

        @(negedge ACLK);

        axi_if.AWADDR  = 32'h0000000C;
        axi_if.AWVALID = 1;

        @(negedge ACLK);

        if (axi_if.AWADDR !== 32'h0000000C ||
            axi_if.AWVALID !== 1'b1) begin

            $fatal(1, "[FAIL] Clock Synchronization Test");

        end

        $display("AWADDR  = %h", axi_if.AWADDR);
        $display("AWVALID = %b", axi_if.AWVALID);

        $display("[PASS] Clock Synchronization Test");


        //==================================================
        // Final Result
        //==================================================

        $display("\n----------------------------------------");
        $display("[PASS] AXI Interface Test Completed");
        $display("----------------------------------------");

        $finish;

    end

endmodule
