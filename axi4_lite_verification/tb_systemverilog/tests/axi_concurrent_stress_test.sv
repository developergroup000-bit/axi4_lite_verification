
`ifndef AXI_CONCURRENT_STRESS_TEST_SV
`define AXI_CONCURRENT_STRESS_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_concurrent_stress_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction init_tr;
        axi_transaction write_tr;
        axi_transaction read_tr;

        bit [31:0] expected_data [0:7];

        integer i;

        setup();

        $display("\n========================================");
        $display("AXI CONCURRENT STRESS TEST");
        $display("========================================");

        init_tr  = new();
        write_tr = new();
        read_tr  = new();

        // Initialize 8 registers
        $display("\nTEST 1: Initialize registers");

        for (i = 0; i < 8; i++) begin

            init_tr.addr = i * 4;
            init_tr.data = 32'h10000000 + i;
            init_tr.strb = 4'b1111;

            env.driver.write_transaction(init_tr);

            if (init_tr.resp !== 2'b00)
                $fatal(1, "[FAIL] Initialization write failed");

        end

        // Prepare concurrent read/write transactions
        for (i = 0; i < 8; i++)
            expected_data[i] = 32'hA5000000 + i;

        $display("\nTEST 2: Concurrent reads and writes");

        fork

            // Write thread: registers 0 to 7
            begin
                for (int j = 0; j < 8; j++) begin

                    write_tr.addr = j * 4;
                    write_tr.data = expected_data[j];
                    write_tr.strb = 4'b1111;

                    env.driver.write_transaction(write_tr);

                    if (write_tr.resp !== 2'b00)
                        $fatal(1, "[FAIL] Concurrent write failed");

                end
            end

            // Read thread: registers 8 to 15
            begin
                for (int j = 8; j < 16; j++) begin

                    read_tr.addr = j * 4;
                    env.driver.read_transaction(read_tr);

                    if (read_tr.resp !== 2'b00)
                        $fatal(1, "[FAIL] Concurrent read response error");

                    if (read_tr.read_data !== 32'h00000000)
                        $fatal(1,
                               "[FAIL] Concurrent read data mismatch at %h",
                               read_tr.addr);

                end
            end

        join

        // Verify final contents of registers 0 to 7
        $display("\nTEST 3: Verify final write data");

        for (i = 0; i < 8; i++) begin

            read_tr.addr = i * 4;
            env.driver.read_transaction(read_tr);

            if (read_tr.read_data !== expected_data[i])
                $fatal(1, "[FAIL] Final data mismatch at %h",
                       read_tr.addr);

        end

        check_results(32);

        $display("\n========================================");
        $display("CONCURRENT STRESS TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
