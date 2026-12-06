
`ifndef AXI_RESET_TEST_SV
`define AXI_RESET_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_reset_test extends axi_base_test;

    axi_transaction tr;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        $display("\n========================================");
        $display("AXI RESET DURING TRANSACTION TEST");
        $display("========================================");

        setup();

        // TEST 1: Create a pending write response
        $display("\nTEST 1: Create pending write response");

        tr = new();
        tr.addr = 32'h00000000;
        tr.data = 32'h12345678;
        tr.strb = 4'b1111;

        // Accept AW and W without accepting B response
        fork
            begin
                @(negedge env.driver.vif.ACLK);
                env.driver.vif.AWADDR  = tr.addr;
                env.driver.vif.AWVALID = 1;

                do @(posedge env.driver.vif.ACLK);
                while (env.driver.vif.AWREADY !== 1'b1);

                @(negedge env.driver.vif.ACLK);
                env.driver.vif.AWVALID = 0;
            end

            begin
                @(negedge env.driver.vif.ACLK);
                env.driver.vif.WDATA  = tr.data;
                env.driver.vif.WSTRB  = tr.strb;
                env.driver.vif.WVALID = 1;

                do @(posedge env.driver.vif.ACLK);
                while (env.driver.vif.WREADY !== 1'b1);

                @(negedge env.driver.vif.ACLK);
                env.driver.vif.WVALID = 0;
            end
        join

        // Wait until response is pending
        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.BVALID !== 1'b1);

        $display("[PASS] Write response is pending");

        // TEST 2: Assert reset during pending response
        $display("\nTEST 2: Assert reset");

        env.driver.vif.ARESETn = 0;

        // Wait for synchronous reset to take effect
        @(posedge env.driver.vif.ACLK);
        #1;

        if (env.driver.vif.BVALID !== 1'b0)
            $fatal(1, "[FAIL] BVALID not cleared by reset");

        if (env.driver.vif.AWREADY !== 1'b1)
            $fatal(1, "[FAIL] AWREADY incorrect during reset");

        if (env.driver.vif.WREADY !== 1'b1)
            $fatal(1, "[FAIL] WREADY incorrect during reset");

        if (env.driver.vif.BRESP !== 2'b00)
            $fatal(1, "[FAIL] BRESP not reset");

        $display("[PASS] Write controller reset verified");

        // TEST 3: Release reset
        $display("\nTEST 3: Release reset");

        env.driver.vif.BREADY = 0;

        repeat (2) @(negedge env.driver.vif.ACLK);

        env.driver.vif.ARESETn = 1;

        @(negedge env.driver.vif.ACLK);

        // TEST 4: Create pending read response
        $display("\nTEST 4: Create pending read response");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARADDR  = 32'h00000000;
        env.driver.vif.ARVALID = 1;
        env.driver.vif.RREADY  = 0;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.ARREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARVALID = 0;

        // Wait for pending read response
        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.RVALID !== 1'b1);

        $display("[PASS] Read response is pending");

        // TEST 5: Reset during pending read response
        $display("\nTEST 5: Reset during pending read response");

        env.driver.vif.ARESETn = 0;

        @(posedge env.driver.vif.ACLK);
        #1;

        if (env.driver.vif.RVALID !== 1'b0)
            $fatal(1, "[FAIL] RVALID not cleared by reset");

        if (env.driver.vif.RDATA !== 32'h00000000)
            $fatal(1, "[FAIL] RDATA not reset");

        if (env.driver.vif.RRESP !== 2'b00)
            $fatal(1, "[FAIL] RRESP not reset");

        if (env.driver.vif.ARREADY !== 1'b1)
            $fatal(1, "[FAIL] ARREADY incorrect during reset");

        $display("[PASS] Read response cleared by reset");

        // Release reset
        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARESETn = 1;

        // TEST 6: AW accepted, W not accepted
        $display("\nTEST 6: Reset after AW handshake only");

        @(negedge env.driver.vif.ACLK);

        env.driver.vif.AWADDR  = 32'h00000008;
        env.driver.vif.AWVALID = 1;
        env.driver.vif.WVALID  = 0;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.AWREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.AWVALID = 0;

        env.driver.vif.ARESETn = 0;

        @(posedge env.driver.vif.ACLK);
        #1;

        if (env.driver.vif.BVALID !== 1'b0)
            $fatal(1, "[FAIL] BVALID asserted after partial AW reset");

        if (env.driver.vif.AWREADY !== 1'b1)
            $fatal(1, "[FAIL] AWREADY not restored");

        if (env.driver.vif.WREADY !== 1'b1)
            $fatal(1, "[FAIL] WREADY not restored");

        $display("[PASS] Partial AW transaction cleared");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARESETn = 1;


        // TEST 7: W accepted, AW not accepted
        $display("\nTEST 7: Reset after W handshake only");

        @(negedge env.driver.vif.ACLK);

        env.driver.vif.WDATA  = 32'hDEADBEEF;
        env.driver.vif.WSTRB  = 4'b1111;
        env.driver.vif.WVALID = 1;
        env.driver.vif.AWVALID = 0;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.WREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.WVALID = 0;

        env.driver.vif.ARESETn = 0;

        @(posedge env.driver.vif.ACLK);
        #1;

        if (env.driver.vif.BVALID !== 1'b0)
            $fatal(1, "[FAIL] BVALID asserted after partial W reset");

        if (env.driver.vif.AWREADY !== 1'b1)
            $fatal(1, "[FAIL] AWREADY not restored");

        if (env.driver.vif.WREADY !== 1'b1)
            $fatal(1, "[FAIL] WREADY not restored");

        $display("[PASS] Partial W transaction cleared");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.ARESETn = 1;

        // TEST 8: Verify fresh transaction works
        $display("\nTEST 8: Verify post-reset write/read");

        tr = new();
        tr.addr = 32'h00000004;
        tr.data = 32'hAABBCCDD;
        tr.strb = 4'b1111;

        env.driver.write_transaction(tr);

        if (tr.resp !== 2'b00)
            $fatal(1, "[FAIL] Post-reset write failed");

        tr = new();
        tr.addr = 32'h00000004;

        env.driver.read_transaction(tr);

        if (tr.resp !== 2'b00 ||
            tr.read_data !== 32'hAABBCCDD)
            $fatal(1, "[FAIL] Post-reset read failed");

        $display("[PASS] Post-reset write/read successful");
        check_results(2);
        $display("\n========================================");
        $display("RESET TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
