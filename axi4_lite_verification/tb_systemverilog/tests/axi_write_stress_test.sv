
`ifndef AXI_WRITE_STRESS_TEST_SV
`define AXI_WRITE_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_write_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        bit [31:0] expected_data [0:7];
        integer i;

        setup();

        $display("\n========================================");
        $display("AXI WRITE STRESS TEST");
        $display("========================================");

        // TEST 1: Write to 8 registers
        $display("\nTEST 1: Writing 8 registers");

        tr = new();

        for (i = 0; i < 8; i++) begin

            expected_data[i] = 32'hA5000000 + i;

            tr.addr = i * 4;
            tr.data = expected_data[i];
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Write response error at address %h",
                       tr.addr);

            $display("[PASS] Write address=%h data=%h",
                     tr.addr, tr.data);
        end

        // TEST 2: Read back all 8 registers
        $display("\nTEST 2: Reading back 8 registers");

        for (i = 0; i < 8; i++) begin

            tr.addr = i * 4;

            env.driver.read_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Read response error at address %h",
                       tr.addr);

            if (tr.read_data !== expected_data[i])
                $fatal(1, "[FAIL] Data mismatch at address %h",
                       tr.addr);

            $display("[PASS] Read address=%h data=%h",
                     tr.addr, tr.read_data);
        end

        check_results(16);

        $display("\n========================================");
        $display("WRITE STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
