
`ifndef AXI_CONCURRENT_RESET_TEST_SV
`define AXI_CONCURRENT_RESET_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_concurrent_reset_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        setup();

        $display("\n========================================");
        $display("CONCURRENT READ/WRITE RESET TEST");
        $display("========================================");

        // Hold both response channels
        env.driver.vif.BREADY = 0;
        env.driver.vif.RREADY = 0;

        // Start write address and data independently
        fork
            begin
                @(negedge env.driver.vif.ACLK);
                env.driver.vif.AWADDR  = 32'h00000000;
                env.driver.vif.AWVALID = 1;

                do @(posedge env.driver.vif.ACLK);
                while (env.driver.vif.AWREADY !== 1'b1);

                @(negedge env.driver.vif.ACLK);
                env.driver.vif.AWVALID = 0;
            end

            begin
                @(negedge env.driver.vif.ACLK);
                env.driver.vif.WDATA  = 32'hAABBCCDD;
                env.driver.vif.WSTRB  = 4'b1111;
                env.driver.vif.WVALID = 1;

                do @(posedge env.driver.vif.ACLK);
                while (env.driver.vif.WREADY !== 1'b1);

                @(negedge env.driver.vif.ACLK);
                env.driver.vif.WVALID = 0;
            end
        join

        // Wait for write response
        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.BVALID !== 1'b1);

        // Start read request
        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARADDR  = 32'h00000000;
        env.driver.vif.ARVALID = 1;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.ARREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARVALID = 0;

        // Wait for read response
        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.RVALID !== 1'b1);

        $display("[PASS] Both write and read responses are pending");

        // Assert reset
        env.driver.vif.ARESETn = 0;

        @(posedge env.driver.vif.ACLK);
        #1;

        if (env.driver.vif.BVALID !== 1'b0)
            $fatal(1, "[FAIL] BVALID not cleared");

        if (env.driver.vif.RVALID !== 1'b0)
            $fatal(1, "[FAIL] RVALID not cleared");

        if (env.driver.vif.BRESP !== 2'b00)
            $fatal(1, "[FAIL] BRESP not reset");

        if (env.driver.vif.RRESP !== 2'b00)
            $fatal(1, "[FAIL] RRESP not reset");

        if (env.driver.vif.RDATA !== 32'h00000000)
            $fatal(1, "[FAIL] RDATA not reset");

        $display("[PASS] Concurrent read/write responses cleared");

        // Release reset
        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARESETn = 1;

        // Verify normal operation after reset
        env.driver.vif.BREADY = 1;
        env.driver.vif.RREADY = 1;

        $display("[PASS] Reset released");
        check_results(0);
        $display("\n========================================");
        $display("CONCURRENT RESET TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
