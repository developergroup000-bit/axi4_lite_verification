
`ifndef AXI_SCOREBOARD_SV
`define AXI_SCOREBOARD_SV

`include "tb_systemverilog/agents/axi_transaction.sv"
`include "tb_systemverilog/environment/axi_coverage.sv"

class axi_scoreboard;

    // Mailbox receives transactions from monitor
    mailbox #(axi_transaction) transaction_mbx;
    axi_coverage coverage;

    // Expected register model: 16 registers x 32 bits
    bit [31:0] expected_mem [0:15];

    integer pass_count;
    integer fail_count;

    // Constructor
    function new(mailbox #(axi_transaction) mbx);

        transaction_mbx = mbx;
        coverage = new();
        pass_count = 0;
        fail_count = 0;

        // Initialize expected registers
        for (int i = 0; i < 16; i++) begin
            expected_mem[i] = 32'h00000000;
        end

    endfunction

    // Check whether address is valid
    function bit is_valid_address(bit [31:0] addr);

        return (addr <= 32'h0000003C &&
                addr[1:0] == 2'b00);

    endfunction

    // Process transactions received from monitor
    task automatic run();

        axi_transaction tr;

        bit [31:0] expected_data;
        bit [1:0] expected_resp;
        bit [3:0] reg_index;

        $display("[SCOREBOARD] Started");

        forever begin

            // Wait for a transaction
            transaction_mbx.get(tr);
            coverage.sample(tr);

            reg_index = tr.addr[5:2];

            if (is_valid_address(tr.addr))
                expected_resp = 2'b00;
            else
                expected_resp = 2'b10;

            //========================================
            // WRITE TRANSACTION CHECK
            //========================================

            if (tr.operation == axi_transaction::WRITE) begin

                $display("\n[SCOREBOARD] Checking WRITE");

                // Check write response
                if (tr.resp !== expected_resp) begin

                    $display("[FAIL] WRITE response mismatch");
                    $display("Expected BRESP = %b", expected_resp);
                    $display("Actual BRESP   = %b", tr.resp);

                    fail_count++;

                end
                else begin

                    // Update expected register model
                    if (expected_resp == 2'b00) begin

                        for (int lane = 0; lane < 4; lane++) begin

                            if (tr.strb[lane]) begin

                                expected_mem[reg_index]
                                    [lane*8 +: 8] =
                                    tr.data[lane*8 +: 8];

                            end

                        end

                    end

                    $display("[PASS] WRITE response check");
                    pass_count++;

                end

            end

            //========================================
            // READ TRANSACTION CHECK
            //========================================

            else if (tr.operation == axi_transaction::READ) begin

                $display("\n[SCOREBOARD] Checking READ");

                // Predict expected read data
                if (expected_resp == 2'b00)
                    expected_data = expected_mem[reg_index];
                else
                    expected_data = 32'h00000000;

                // Check read response
                if (tr.resp !== expected_resp) begin

                    $display("[FAIL] READ response mismatch");
                    $display("Expected RRESP = %b", expected_resp);
                    $display("Actual RRESP   = %b", tr.resp);

                    fail_count++;

                end
                else if (tr.read_data !== expected_data) begin

                    $display("[FAIL] READ data mismatch");
                    $display("Address        = %h", tr.addr);
                    $display("Expected Data  = %h", expected_data);
                    $display("Actual Data    = %h", tr.read_data);

                    fail_count++;

                end
                else begin

                    $display("[PASS] READ response check");
                    $display("[PASS] READ data check");

                    pass_count++;

                end

            end

            else begin

                $display("[FAIL] Unknown transaction operation");
                fail_count++;

            end

        end

    endtask

    // Print final scoreboard results
    task automatic report();

        $display("\n========================================");
        $display("AXI SCOREBOARD REPORT");
        $display("========================================");

        $display("Passed Transactions : %0d", pass_count);
        $display("Failed Transactions : %0d", fail_count);

        if (fail_count == 0)
            $display("[PASS] SCOREBOARD PASSED");
        else
            $display("[FAIL] SCOREBOARD FAILED");

        $display("========================================");

        coverage.report();
    endtask

endclass

`endif
