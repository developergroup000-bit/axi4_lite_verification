
`ifndef AXI_BACKPRESSURE_STRESS_TEST_SV
`define AXI_BACKPRESSURE_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_backpressure_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        bit [31:0] expected_data;
        integer reg_index;
        integer b_delay;
        integer r_delay;
        integer i;

        setup();

        $display("\n========================================");
        $display("AXI BACKPRESSURE STRESS TEST");
        $display("========================================");

        tr = new();

        for (i = 0; i < 20; i++) begin

            reg_index = $urandom_range(0, 15);
            expected_data = $urandom;

            b_delay = $urandom_range(0, 10);
            r_delay = $urandom_range(0, 10);

            env.driver.set_backpressure(b_delay, r_delay);

            // Write transaction
            tr.addr = reg_index * 4;
            tr.data = expected_data;
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Write response error");

            // Read transaction
            tr.addr = reg_index * 4;

            env.driver.read_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Read response error");

            if (tr.read_data !== expected_data)
                $fatal(1,
                       "[FAIL] Data mismatch at address %h Expected=%h Actual=%h",
                       tr.addr, expected_data, tr.read_data);

            $display("[PASS] Iteration=%0d Addr=%h BDelay=%0d RDelay=%0d",
                     i + 1, tr.addr, b_delay, r_delay);

        end

        // Restore default backpressure
        env.driver.set_backpressure(0, 0);

        check_results(40);

        $display("\n========================================");
        $display("BACKPRESSURE STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
