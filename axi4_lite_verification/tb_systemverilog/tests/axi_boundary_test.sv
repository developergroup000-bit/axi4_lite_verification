
`ifndef AXI_BOUNDARY_TEST_SV
`define AXI_BOUNDARY_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_boundary_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        logic [31:0] addresses [0:5];
        logic [1:0] expected_resp [0:5];
        integer i;

        setup();

        tr = new();

        addresses[0] = 32'h00000000;
        addresses[1] = 32'h0000003C;
        addresses[2] = 32'h00000001;
        addresses[3] = 32'h0000003D;
        addresses[4] = 32'h00000040;
        addresses[5] = 32'h00000044;

        expected_resp[0] = 2'b00;
        expected_resp[1] = 2'b00;
        expected_resp[2] = 2'b10;
        expected_resp[3] = 2'b10;
        expected_resp[4] = 2'b10;
        expected_resp[5] = 2'b10;

        $display("\n========================================");
        $display("AXI ADDRESS BOUNDARY TEST");
        $display("========================================");

        for (i = 0; i < 6; i++) begin

            $display("\nTEST %0d: Address = %08h",
                     i + 1, addresses[i]);

            tr.addr = addresses[i];
            tr.data = 32'h12340000 + i;
            tr.strb = 4'b1111;

            env.driver.write_transaction(tr);

            if (tr.resp !== expected_resp[i])
                $fatal(1, "[FAIL] Incorrect write response");

            env.driver.read_transaction(tr);

            if (tr.resp !== expected_resp[i])
                $fatal(1, "[FAIL] Incorrect read response");

            $display("[PASS] Address boundary check");

        end

        check_results(12);

        $display("\n========================================");
        $display("ADDRESS BOUNDARY TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
