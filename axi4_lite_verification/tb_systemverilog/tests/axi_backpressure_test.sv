
`ifndef AXI_BACKPRESSURE_TEST_SV
`define AXI_BACKPRESSURE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_backpressure_test extends axi_base_test;

    axi_transaction write_tr;
    axi_transaction read_tr;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        $display("\n========================================");
        $display("AXI BACKPRESSURE TEST");
        $display("========================================");

        setup();

        // Apply response backpressure
        env.driver.set_backpressure(5, 7);

        // TEST 1: WRITE RESPONSE
        $display("\nTEST 1: Write response backpressure");

        write_tr = new();

        write_tr.addr = 32'h00000000;
        write_tr.data = 32'hAABBCCDD;
        write_tr.strb = 4'b1111;

        env.driver.write_transaction(write_tr);

        // TEST 2: READ RESPONSE
        $display("\nTEST 2: Read response backpressure");

        read_tr = new();
        read_tr.addr = 32'h00000000;

        env.driver.read_transaction(read_tr);

        if (read_tr.read_data !== 32'hAABBCCDD)
            $fatal(1, "[FAIL] Read data mismatch");

        $display("[PASS] Read response received after backpressure");
        $display("[PASS] Read data = %h", read_tr.read_data);

        // Scoreboard checks both transactions
        check_results(2);

        $display("\n========================================");
        $display("BACKPRESSURE TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
