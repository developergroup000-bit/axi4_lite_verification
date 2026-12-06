
`ifndef AXI_CONCURRENT_TEST_SV
`define AXI_CONCURRENT_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_concurrent_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction write_tr;
        axi_transaction read_tr;

        setup();

        write_tr = new();
        read_tr  = new();

        $display("\n========================================");
        $display("AXI CONCURRENT READ/WRITE TEST");
        $display("========================================");

        // Initialize read address
        write_tr.addr = 32'h00000000;
        write_tr.data = 32'h12345678;
        write_tr.strb = 4'b1111;

        env.driver.write_transaction(write_tr);

        // Concurrent write and read on separate addresses
        write_tr.addr = 32'h00000004;
        write_tr.data = 32'hAABBCCDD;
        write_tr.strb = 4'b1111;

        read_tr.addr = 32'h00000000;

        fork
            begin
                env.driver.write_transaction(write_tr);
            end

            begin
                env.driver.read_transaction(read_tr);
            end
        join

        if (read_tr.read_data !== 32'h12345678)
            $fatal(1, "[FAIL] Concurrent read returned incorrect data");

        $display("[PASS] Concurrent read completed correctly");

        // Verify the concurrent write
        read_tr.addr = 32'h00000004;
        env.driver.read_transaction(read_tr);

        if (read_tr.read_data !== 32'hAABBCCDD)
            $fatal(1, "[FAIL] Concurrent write data incorrect");

        $display("[PASS] Concurrent write completed correctly");

        check_results(4);

        $display("\n========================================");
        $display("CONCURRENT TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
