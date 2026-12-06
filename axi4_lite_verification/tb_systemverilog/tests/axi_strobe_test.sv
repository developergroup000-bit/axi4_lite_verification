
`ifndef AXI_STROBE_TEST_SV
`define AXI_STROBE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_strobe_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        logic [31:0] expected_data;
        logic [3:0] strobe;
        logic [31:0] write_data;
        integer i;
        integer lane;

        $display("----------------------------------------");
        $display("AXI BYTE STROBE TEST");
        $display("----------------------------------------");

        setup();

        // TEST 1: Initialize register
        tr = new();
        tr.addr = 32'h00000000;
        tr.data = 32'h00000000;
        tr.strb = 4'b1111;
        write_data = 32'hA1B2C3D4;

        env.driver.write_transaction(tr);

        if (tr.resp != 2'b00)
            $fatal(1, "[FAIL] Initial write failed");

        expected_data = 32'h00000000;

        $display("[PASS] Register initialized");

        // TEST 2: Exercise all 16 WSTRB combinations
        for (i = 0; i < 16; i = i + 1) begin

            strobe = 4'(i);

            tr = new();
            tr.addr = 32'h00000000;
            tr.data = 32'hA1B2C3D4;
            tr.strb = strobe;

            env.driver.write_transaction(tr);

            if (tr.resp != 2'b00)
                $fatal(1, "[FAIL] WSTRB %b response error", strobe);

            // Update expected register data byte by byte
            for (lane = 0; lane < 4; lane = lane + 1) begin

                if (strobe[lane]) begin
                    expected_data[lane*8 +: 8] = write_data[lane*8 +: 8];
                end

            end

            $display("[PASS] WSTRB = %b", strobe);

        end

        // TEST 3: Verify final register contents
        tr = new();
        tr.addr = 32'h00000000;

        env.driver.read_transaction(tr);

        if (tr.resp != 2'b00)
            $fatal(1, "[FAIL] Final read response error");

        if (tr.read_data !== expected_data)
            $fatal(1,
                "[FAIL] Data mismatch: expected=%h actual=%h",
                expected_data, tr.read_data);

        $display("[PASS] All 16 WSTRB combinations verified");
        $display("[PASS] Expected data = %h", expected_data);
        $display("[PASS] Actual data   = %h", tr.read_data);

        // 1 initialization + 16 writes + 1 read
        check_results(18);

        $display("----------------------------------------");
        $display("ALL BYTE STROBE TESTS PASSED");
        $display("----------------------------------------");

    endtask

endclass

`endif
