
`ifndef AXI_SEQUENCE_TEST_SV
`define AXI_SEQUENCE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_sequence_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction write_tr0;
        axi_transaction write_tr1;
        axi_transaction read_tr0;
        axi_transaction read_tr1;

        $display("----------------------------------------");
        $display("AXI SEQUENCE TEST");
        $display("----------------------------------------");

        setup();

        // STEP 1: Write register 0
        $display("\nSTEP 1: Write address 0x00");

        write_tr0 = new();
        write_tr0.addr = 32'h00000000;
        write_tr0.data = 32'hAAAAAAAA;
        write_tr0.strb = 4'b1111;

        env.driver.write_transaction(write_tr0);

        if (write_tr0.resp != 2'b00)
            $fatal(1, "[FAIL] Write 0 response error");

        $display("[PASS] Write 0");

        // STEP 2: Write register 1
        $display("\nSTEP 2: Write address 0x04");

        write_tr1 = new();
        write_tr1.addr = 32'h00000004;
        write_tr1.data = 32'hBBBBBBBB;
        write_tr1.strb = 4'b1111;

        env.driver.write_transaction(write_tr1);

        if (write_tr1.resp != 2'b00)
            $fatal(1, "[FAIL] Write 1 response error");

        $display("[PASS] Write 1");

        // STEP 3: Read register 0
        $display("\nSTEP 3: Read address 0x00");

        read_tr0 = new();
        read_tr0.addr = 32'h00000000;

        env.driver.read_transaction(read_tr0);

        if (read_tr0.resp != 2'b00)
            $fatal(1, "[FAIL] Read 0 response error");

        if (read_tr0.read_data != 32'hAAAAAAAA)
            $fatal(1, "[FAIL] Read 0 data mismatch");

        $display("[PASS] Read 0 = %h", read_tr0.read_data);

        // STEP 4: Read register 1
        $display("\nSTEP 4: Read address 0x04");

        read_tr1 = new();
        read_tr1.addr = 32'h00000004;

        env.driver.read_transaction(read_tr1);

        if (read_tr1.resp != 2'b00)
            $fatal(1, "[FAIL] Read 1 response error");

        if (read_tr1.read_data != 32'hBBBBBBBB)
            $fatal(1, "[FAIL] Read 1 data mismatch");

        $display("[PASS] Read 1 = %h", read_tr1.read_data);

        // Check all four monitored transactions
        check_results(4);

        $display("\n----------------------------------------");
        $display("ALL SEQUENCE TESTS PASSED");
        $display("----------------------------------------");

    endtask

endclass

`endif
