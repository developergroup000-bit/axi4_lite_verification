
`ifndef AXI_RANDOM_STRESS_TEST_SV
`define AXI_RANDOM_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_random_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        bit [31:0] expected_data;
        integer reg_index;
        integer i;

        setup();

        $display("\n========================================");
        $display("AXI RANDOMIZED STRESS TEST");
        $display("========================================");

        tr = new();

        for (i = 0; i < 50; i++) begin

            // Select a random valid register
            reg_index = $urandom_range(0, 15);

            // Generate random write data
            expected_data = $urandom;

            // Write transaction
            tr.addr = reg_index * 4;
            tr.data = expected_data;
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Write response error at address %h",
                       tr.addr);

            // Read transaction
            tr.addr = reg_index * 4;

            env.driver.read_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Read response error at address %h",
                       tr.addr);

            if (tr.read_data !== expected_data)
                $fatal(1,
                       "[FAIL] Data mismatch at address %h Expected=%h Actual=%h",
                       tr.addr, expected_data, tr.read_data);

            $display("[PASS] Iteration=%0d Address=%h Data=%h",
                     i + 1, tr.addr, tr.read_data);

        end

        check_results(100);

        $display("\n========================================");
        $display("RANDOMIZED STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
