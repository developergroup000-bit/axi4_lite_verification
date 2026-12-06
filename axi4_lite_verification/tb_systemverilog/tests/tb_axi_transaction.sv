
`include "tb_systemverilog/agents/axi_generator.sv"

module tb_axi_transaction;

    axi_transaction tr;
    axi_generator   gen;

    integer transaction_count = 0;
    bit [1:0] expected_resp;

    // --------------------------------------------
    // Task 1: Verify transaction class directly
    // --------------------------------------------

    task automatic test_transaction_class();

        begin

            $display("\n================================");
            $display("TEST 1: TRANSACTION CLASS");
            $display("================================");

            tr = new();

            // Enable valid address constraint
            tr.valid_address_c.constraint_mode(1);
            tr.unaligned_address_c.constraint_mode(0);
            tr.out_of_range_address_c.constraint_mode(0);

            // Test READ transactions
            repeat (5) begin

                if (tr.randomize() with {
                    operation == axi_transaction::READ;
                } == 0)
                    $fatal(1, "Transaction READ randomization failed");

                if (!tr.is_valid_address())
                    $fatal(1, "Invalid READ address");

                if (tr.data != 0 || tr.strb != 0)
                    $fatal(1, "READ data/strobe check failed");

                if (tr.get_expected_response() != 2'b00)
                    $fatal(1, "READ expected response check failed");

                tr.display();
                transaction_count++;

            end

            // Test WRITE transactions
            repeat (5) begin

                if (tr.randomize() with {
                    operation == axi_transaction::WRITE;
                } == 0)
                    $fatal(1, "Transaction WRITE randomization failed");

                if (!tr.is_valid_address())
                    $fatal(1, "Invalid WRITE address");

                if (tr.get_expected_response() != 2'b00)
                    $fatal(1, "WRITE expected response check failed");

                tr.display();
                transaction_count++;

            end

            $display("[PASS] Transaction class tests");

        end

    endtask

    // --------------------------------------------
    // Task 2: Verify generator
    // --------------------------------------------

    task automatic run_generator_test(
        input string category,
        input axi_transaction::operation_t op,
        input axi_generator::address_mode_t mode,
        input integer count
    );

        begin

            $display("\n================================");
            $display("GENERATOR: %s - %s",
                     category,
                     op == axi_transaction::READ ? "READ" : "WRITE");
            $display("================================");

            repeat (count) begin

                // Generate transaction
                gen.generate_transaction(op, mode);

                // Check READ fields
                if (op == axi_transaction::READ) begin

                    if (gen.tr.data != 32'h00000000 ||
                        gen.tr.strb != 4'b0000)
                        $fatal(1, "Generator READ fields check failed");

                end

                // Check address category and expected response
                case (mode)

                    axi_generator::VALID: begin

                        if (!gen.tr.is_valid_address())
                            $fatal(1, "Generator valid address check failed");

                        expected_resp = 2'b00;

                    end

                    axi_generator::UNALIGNED: begin

                        if (gen.tr.addr > 32'h0000003F ||
                            gen.tr.addr[1:0] == 2'b00)
                            $fatal(1, "Generator unaligned address check failed");

                        expected_resp = 2'b10;

                    end

                    axi_generator::OUT_OF_RANGE: begin

                        if (gen.tr.addr <= 32'h0000003C ||
                            gen.tr.addr[1:0] != 2'b00)
                            $fatal(1, "Generator out-of-range check failed");

                        expected_resp = 2'b10;

                    end

                    default:
                        $fatal(1, "Unknown address mode");

                endcase

                // Verify expected response
                if (gen.tr.get_expected_response() != expected_resp)
                    $fatal(1, "Generator expected response check failed");

                transaction_count++;

            end

            $display("[PASS] Generator %s %s",
                     category,
                     op == axi_transaction::READ ? "READ" : "WRITE");

        end

    endtask

    // --------------------------------------------
    // Main test
    // --------------------------------------------

    initial begin

        transaction_count = 0;

        $display("\n================================");
        $display("AXI TRANSACTION AND GENERATOR TEST");
        $display("================================");

        // Test transaction class directly
        test_transaction_class();

        // Create generator
        gen = new();

        $display("\n================================");
        $display("TEST 2: GENERATOR");
        $display("================================");

        // Valid addresses
        run_generator_test(
            "VALID",
            axi_transaction::READ,
            axi_generator::VALID,
            5
        );

        run_generator_test(
            "VALID",
            axi_transaction::WRITE,
            axi_generator::VALID,
            5
        );

        // Unaligned addresses
        run_generator_test(
            "UNALIGNED",
            axi_transaction::READ,
            axi_generator::UNALIGNED,
            5
        );

        run_generator_test(
            "UNALIGNED",
            axi_transaction::WRITE,
            axi_generator::UNALIGNED,
            5
        );

        // Out-of-range addresses
        run_generator_test(
            "OUT_OF_RANGE",
            axi_transaction::READ,
            axi_generator::OUT_OF_RANGE,
            5
        );

        run_generator_test(
            "OUT_OF_RANGE",
            axi_transaction::WRITE,
            axi_generator::OUT_OF_RANGE,
            5
        );

        // Final result
        $display("\n================================");
        $display("ALL TESTS PASSED");
        $display("TRANSACTION CLASS: PASS");
        $display("GENERATOR: PASS");
        $display("TOTAL TRANSACTIONS: %0d",
                 transaction_count);
        $display("================================");

        $finish;

    end

endmodule
