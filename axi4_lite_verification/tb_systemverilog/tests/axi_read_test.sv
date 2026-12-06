
`ifndef AXI_READ_TEST_SV
`define AXI_READ_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_read_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction write_tr;
        axi_transaction read_tr;

        $display("----------------------------------------");
        $display("AXI READ TEST");
        $display("----------------------------------------");

        setup();

        // Initialize register with a write
        write_tr = new();
        write_tr.addr = 32'h00000004;
        write_tr.data = 32'h12345678;
        write_tr.strb = 4'b1111;

        env.driver.write_transaction(write_tr);

        if (write_tr.resp != 2'b00)
            $fatal(1, "[FAIL] Setup write response error");

        // Read the same register
        read_tr = new();
        read_tr.addr = 32'h00000004;

        env.driver.read_transaction(read_tr);

        if (read_tr.resp != 2'b00)
            $fatal(1, "[FAIL] Read response error");

        if (read_tr.read_data != 32'h12345678)
            $fatal(1, "[FAIL] Read data mismatch");

        $display("[PASS] Read Transaction");
        $display("[PASS] Read Data = %h", read_tr.read_data);

        // Scoreboard checks both setup write and read
        check_results(2);

        $display("ALL READ TESTS PASSED");

    endtask

endclass

`endif
