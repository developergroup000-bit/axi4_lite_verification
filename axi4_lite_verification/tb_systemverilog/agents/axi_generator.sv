
`include "tb_systemverilog/agents/axi_transaction.sv"

class axi_generator;

    // Address category
    typedef enum bit [1:0] {
        VALID,
        UNALIGNED,
        OUT_OF_RANGE
    } address_mode_t;

    // Transaction object
    axi_transaction tr;

    // Constructor
    function new();
        tr = new();
    endfunction

    // Generate transaction
    task automatic generate_transaction(
        input axi_transaction::operation_t op,
        input address_mode_t mode
    );

        begin

            // Select address constraint
            case (mode)

                VALID: begin
                    tr.valid_address_c.constraint_mode(1);
                    tr.unaligned_address_c.constraint_mode(0);
                    tr.out_of_range_address_c.constraint_mode(0);
                end

                UNALIGNED: begin
                    tr.valid_address_c.constraint_mode(0);
                    tr.unaligned_address_c.constraint_mode(1);
                    tr.out_of_range_address_c.constraint_mode(0);
                end

                OUT_OF_RANGE: begin
                    tr.valid_address_c.constraint_mode(0);
                    tr.unaligned_address_c.constraint_mode(0);
                    tr.out_of_range_address_c.constraint_mode(1);
                end

                default:
                    $fatal(1, "Unknown address mode");

            endcase

            // Randomize transaction
            if (tr.randomize() with { operation == op; } == 0)
                $fatal(1, "Transaction randomization failed");

            // Display generated transaction
            tr.display();

        end

    endtask

endclass
