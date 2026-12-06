
`ifndef AXI_BASE_TEST_SV
`define AXI_BASE_TEST_SV

`include "tb_systemverilog/environment/axi_env.sv"

class axi_base_test;

    axi_env env;

    // Constructor
    function new(virtual axi_interface vif_arg);
        env = new(vif_arg);
    endfunction

    // Common test initialization
    task automatic setup();
        env.run();
        env.initialize();
        env.release_reset();
    endtask

    // Common scoreboard checking
    task automatic check_results(input integer expected_passes);

        #1;

        env.scoreboard.report();

        if (env.scoreboard.fail_count != 0)
            $fatal(1, "[FAIL] Scoreboard failures detected");

        if (env.scoreboard.pass_count != expected_passes)
            $fatal(1, "[FAIL] Unexpected scoreboard pass count");

        $display("[PASS] Scoreboard verification");

    endtask

    // Virtual run method
    virtual task run();

        $display("[INFO] Base test run method");

    endtask

endclass

`endif
