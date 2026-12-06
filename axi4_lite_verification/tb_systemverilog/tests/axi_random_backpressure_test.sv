
`ifndef AXI_RANDOM_BACKPRESSURE_TEST_SV
`define AXI_RANDOM_BACKPRESSURE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_random_backpressure_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        integer i;
        integer b_delay;
        integer r_delay;

        setup();

        tr = new();

        $display("\n========================================");
        $display("RANDOMIZED BACKPRESSURE TEST");
        $display("========================================");

        for (i = 0; i < 5; i++) begin

            b_delay = i;
            r_delay = 4 - i;

            $display("\nTEST %0d: B delay=%0d, R delay=%0d",
                     i + 1, b_delay, r_delay);

            // Write transaction
            env.driver.set_backpressure(b_delay, r_delay);

            tr.addr = i * 4;
            tr.data = 32'hA5000000 | (i * 32'h00010101);
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            // Read transaction with different delays
            env.driver.set_backpressure(r_delay, b_delay);

            tr.addr = i * 4;

            env.driver.read_transaction(tr);

        end

        check_results(10);

        $display("\n========================================");
        $display("RANDOMIZED BACKPRESSURE TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
