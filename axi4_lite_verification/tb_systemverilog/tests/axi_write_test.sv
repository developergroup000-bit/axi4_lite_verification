
`ifndef AXI_WRITE_TEST_SV
`define AXI_WRITE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_write_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;

        $display("----------------------------------------");
        $display("AXI WRITE TEST");
        $display("----------------------------------------");

        setup();

        tr = new();
        tr.addr = 32'h00000004;
        tr.data = 32'h12345678;
        tr.strb = 4'b1111;

        env.driver.write_transaction(tr);

        if (tr.resp != 2'b00)
            $fatal(1, "[FAIL] Write response error");

        $display("[PASS] Write Transaction");

        check_results(1);

        $display("ALL WRITE TESTS PASSED");

    endtask

endclass

`endif
