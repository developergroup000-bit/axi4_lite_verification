`ifndef AXI_TRANSACTION_SV
`define AXI_TRANSACTION_SV
class axi_transaction;

    // Transaction operation
    typedef enum bit {
        READ,
        WRITE
    } operation_t;

    /* verilator lint_off UNDRIVEN */
    /* verilator lint_off UNUSEDSIGNAL */

    rand operation_t operation;
    // Random transaction fields
    rand bit [31:0] addr;
    rand bit [31:0] data;
    rand bit [3:0]  strb;

    // Actual response field (will be used when connected to DUT)
    bit [1:0] resp = 2'b00;
    bit [31:0] read_data;

    // Valid aligned addresses
    constraint valid_address_c {
        addr inside {[32'h00000000:32'h0000003C]};
        addr[1:0] == 2'b00;
    }

    // Unaligned addresses
    constraint unaligned_address_c {
        addr inside {[32'h00000000:32'h0000003F]};
        addr[1:0] != 2'b00;
    }

    // Out-of-range aligned addresses
    constraint out_of_range_address_c {
        addr > 32'h0000003C;
        addr[1:0] == 2'b00;
    }

    // READ transactions do not use write data or strobes
    constraint read_write_fields_c {
        if (operation == READ) {
            data == 32'h00000000;
            strb == 4'b0000;
        }
    }

    // --------------------------------
    // Helper 1: Check valid address
    // --------------------------------

    function bit is_valid_address();

        return (addr <= 32'h0000003C &&
                addr[1:0] == 2'b00);

    endfunction

    // --------------------------------
    // Helper 2: Calculate expected response
    // --------------------------------

    function bit [1:0] get_expected_response();

        if (is_valid_address())
            return 2'b00;  // OKAY
        else
            return 2'b10;  // SLVERR

    endfunction

    // --------------------------------
    // Display transaction
    // --------------------------------

    function void display();

        $display("--------------------------------");
        $display("AXI Transaction");

        $display("Operation          : %s",
                operation == WRITE ? "WRITE" : "READ");

        $display("Address            : 0x%08h", addr);
        $display("Data               : 0x%08h", data);
        $display("Strobe             : %04b", strb);

        $display("Address Valid      : %s",
                is_valid_address() ? "YES" : "NO");

        $display("Expected Response  : %02b",
                get_expected_response());

        $display("Actual Response    : %02b", resp);

        $display("--------------------------------");

    endfunction

endclass

`endif
