
`ifndef AXI_RANDOM_TEST_SV
`define AXI_RANDOM_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"
`include "tb_systemverilog/agents/axi_generator.sv"

class axi_random_test extends axi_base_test;

    axi_generator gen;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
        gen = new();
    endfunction

    virtual task run();

        integer op_idx;
        integer mode_idx;
        integer repeat_idx;

        axi_transaction::operation_t op;
        axi_generator::address_mode_t mode;

        logic [1:0] expected_resp;

        $display("----------------------------------------");
        $display("AXI RANDOMIZED TEST");
        $display("----------------------------------------");

        setup();

        // WRITE first, then READ
        for (op_idx = 0; op_idx < 2; op_idx = op_idx + 1) begin

            if (op_idx == 0)
                op = axi_transaction::WRITE;
            else
                op = axi_transaction::READ;

            // Test all three address modes
            for (mode_idx = 0; mode_idx < 3; mode_idx = mode_idx + 1) begin

                case (mode_idx)
                    0: mode = axi_generator::VALID;
                    1: mode = axi_generator::UNALIGNED;
                    2: mode = axi_generator::OUT_OF_RANGE;
                    default: mode = axi_generator::VALID;
                endcase

                // Generate five transactions per combination
                for (repeat_idx = 0; repeat_idx < 5;
                     repeat_idx = repeat_idx + 1) begin

                    gen.generate_transaction(op, mode);

                    expected_resp = gen.tr.get_expected_response();

                    if (op == axi_transaction::WRITE) begin

                        env.driver.write_transaction(gen.tr);

                    end
                    else begin

                        env.driver.read_transaction(gen.tr);

                    end

                    if (gen.tr.resp !== expected_resp)
                        $fatal(1, "[FAIL] Unexpected AXI response");

                    if (gen.tr.resp == 2'b00)
                        $display("[PASS] Random transaction response OKAY");
                    else
                        $display("[PASS] Random transaction response SLVERR");

                end
            end
        end

        // 2 operations x 3 address modes x 5 repetitions
        check_results(30);

        $display("\n----------------------------------------");
        $display("ALL RANDOMIZED TESTS PASSED");
        $display("----------------------------------------");

    endtask

endclass

`endif
