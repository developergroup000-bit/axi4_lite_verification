
`ifndef AXI_RANDOM_STROBE_STRESS_TEST_SV
`define AXI_RANDOM_STROBE_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_random_strobe_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        bit [31:0] expected_mem [0:15];
        bit [3:0] strobe;
        integer reg_index;
        integer i;
        integer lane;

        setup();

        $display("\n========================================");
        $display("RANDOMIZED STROBE STRESS TEST");
        $display("========================================");

        tr = new();

        // Initialize expected memory
        for (i = 0; i < 16; i++)
            expected_mem[i] = 32'h00000000;

        // Perform 50 randomized partial writes and readbacks
        for (i = 0; i < 50; i++) begin

            reg_index = $urandom_range(0, 15);
            strobe = 4'($urandom_range(0, 15));

            tr.addr = reg_index * 4;
            tr.data = $urandom;
            tr.strb = strobe;

            // Update expected memory byte by byte
            for (lane = 0; lane < 4; lane++) begin
                if (strobe[lane])
                    expected_mem[reg_index][lane*8 +: 8] =
                        tr.data[lane*8 +: 8];
            end

            // Write transaction
            env.driver.write_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Write response error");

            // Read back modified register
            tr.addr = reg_index * 4;

            env.driver.read_transaction(tr);

            if (tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Read response error");

            if (tr.read_data !== expected_mem[reg_index])
                $fatal(1,
                       "[FAIL] Data mismatch Addr=%h Expected=%h Actual=%h",
                       tr.addr, expected_mem[reg_index], tr.read_data);

            $display("[PASS] Iteration=%0d Addr=%h WSTRB=%b Data=%h",
                     i + 1, tr.addr, strobe, tr.read_data);

        end

        check_results(100);

        $display("\n========================================");
        $display("RANDOMIZED STROBE STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
