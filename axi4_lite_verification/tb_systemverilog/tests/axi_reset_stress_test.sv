
`ifndef AXI_RESET_STRESS_TEST_SV
`define AXI_RESET_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_reset_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        bit [31:0] expected_data;
        integer i;

        setup();

        $display("\n========================================");
        $display("AXI RESET STRESS TEST");
        $display("========================================");

        tr = new();

        for (i = 0; i < 5; i++) begin

            $display("\nRESET CYCLE %0d", i + 1);

            // Assert synchronous reset
            @(negedge env.driver.vif.ACLK);
            env.driver.vif.ARESETn = 0;

            // Wait for synchronous reset
            @(posedge env.driver.vif.ACLK);
            #1;

            // Verify reset state
            if (env.driver.vif.BVALID !== 1'b0)
                $fatal(1, "[FAIL] BVALID not cleared");

            if (env.driver.vif.RVALID !== 1'b0)
                $fatal(1, "[FAIL] RVALID not cleared");

            if (env.driver.vif.BRESP !== 2'b00)
                $fatal(1, "[FAIL] BRESP reset incorrect");

            if (env.driver.vif.RRESP !== 2'b00)
                $fatal(1, "[FAIL] RRESP reset incorrect");

            if (env.driver.vif.AWREADY !== 1'b1)
                $fatal(1, "[FAIL] AWREADY not restored");

            if (env.driver.vif.WREADY !== 1'b1)
                $fatal(1, "[FAIL] WREADY not restored");

            if (env.driver.vif.ARREADY !== 1'b1)
                $fatal(1, "[FAIL] ARREADY not restored");

            $display("[PASS] Reset signals verified");

            // Release reset
            @(negedge env.driver.vif.ACLK);
            env.driver.vif.ARESETn = 1;

            // Wait for normal operation
            @(posedge env.driver.vif.ACLK);

            // Generate fresh data
            expected_data = $urandom;

            // Write after reset
            tr.addr = i * 4;
            tr.data = expected_data;
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Post-reset write failed");

            // Read back
            tr.addr = i * 4;

            env.driver.read_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Post-reset read failed");

            if (tr.read_data !== expected_data)
                $fatal(1, "[FAIL] Post-reset data mismatch");

            $display("[PASS] Post-reset write/read verified");

        end

        check_results(10);

        $display("\n========================================");
        $display("RESET STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
