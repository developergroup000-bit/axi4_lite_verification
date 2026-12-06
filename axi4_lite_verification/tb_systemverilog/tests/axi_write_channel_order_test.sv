
`ifndef AXI_WRITE_CHANNEL_ORDER_TEST_SV
`define AXI_WRITE_CHANNEL_ORDER_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_write_channel_order_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        setup();

        $display("\n========================================");
        $display("AXI WRITE CHANNEL ORDER TEST");
        $display("========================================");

        // TEST 1: W channel before AW channel
        $display("\nTEST 1: W before AW");

        env.driver.vif.BREADY = 1;

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.WDATA  = 32'h11112222;
        env.driver.vif.WSTRB  = 4'b1111;
        env.driver.vif.WVALID = 1;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.WREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.WVALID = 0;

        // Send AW after W has been accepted
        @(negedge env.driver.vif.ACLK);
        env.driver.vif.AWADDR  = 32'h00000000;
        env.driver.vif.AWVALID = 1;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.AWREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.AWVALID = 0;

        // Wait for write response
        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.BVALID !== 1'b1);

        if (env.driver.vif.BRESP !== 2'b00)
            $fatal(1, "[FAIL] W-before-AW response incorrect");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.BREADY = 1;

        $display("[PASS] W-before-AW transaction completed");

        // TEST 2: AW channel before W channel
        $display("\nTEST 2: AW before W");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.AWADDR  = 32'h00000004;
        env.driver.vif.AWVALID = 1;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.AWREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.AWVALID = 0;

        // Send W after AW has been accepted
        @(negedge env.driver.vif.ACLK);
        env.driver.vif.WDATA  = 32'h33334444;
        env.driver.vif.WSTRB  = 4'b1111;
        env.driver.vif.WVALID = 1;

        do @(posedge env.driver.vif.ACLK);
        while (env.driver.vif.WREADY !== 1'b1);

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.WVALID = 0;

        do @(negedge env.driver.vif.ACLK);
        while (env.driver.vif.BVALID !== 1'b1);

        if (env.driver.vif.BRESP !== 2'b00)
            $fatal(1, "[FAIL] AW-before-W response incorrect");

        @(negedge env.driver.vif.ACLK);
        env.driver.vif.BREADY = 1;

        $display("[PASS] AW-before-W transaction completed");
        // Verify both writes through normal reads
        begin
            axi_transaction tr;

            tr = new();

            tr.addr = 32'h00000000;
            env.driver.read_transaction(tr);

            if (tr.read_data !== 32'h11112222)
                $fatal(1, "[FAIL] First write data mismatch");

            tr.addr = 32'h00000004;
            env.driver.read_transaction(tr);

            if (tr.read_data !== 32'h33334444)
                $fatal(1, "[FAIL] Second write data mismatch");

            $display("[PASS] Both write values verified");
        end

        check_results(4);
        $display("\n========================================");
        $display("WRITE CHANNEL ORDER TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
