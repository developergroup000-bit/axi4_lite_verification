
`ifndef AXI_RANDOM_STROBE_TEST_SV
`define AXI_RANDOM_STROBE_TEST_SV

`include "tb_systemverilog/tests/axi_base_test.sv"

class axi_random_strobe_test extends axi_base_test;

    function new(virtual axi_interface vif_arg);
        super.new(vif_arg);
    endfunction

    virtual task run();

        axi_transaction tr;
        logic [31:0] expected_data;
        logic [3:0] strobe;
        integer i;

        setup();

        tr = new();
        expected_data = 32'h00000000;

        $display("\n========================================");
        $display("RANDOMIZED WSTRB TEST");
        $display("========================================");

        // Initialize register
        tr.addr = 32'h00000000;
        tr.data = 32'h00000000;
        tr.strb = 4'b1111;
        env.driver.write_transaction(tr);

        // Test all 16 strobe combinations
        for (i = 0; i < 16; i++) begin

            strobe = i[3:0];
            tr.addr = 32'h00000000;
            tr.data = 32'hA1B2C3D4;
            tr.strb = strobe;

            env.driver.write_transaction(tr);

            // Update expected value byte by byte
            for (integer lane = 0; lane < 4; lane++) begin
                if (strobe[lane])
                    expected_data[lane*8 +: 8] =
                        tr.data[lane*8 +: 8];
            end

            tr.addr = 32'h00000000;
            env.driver.read_transaction(tr);

            if (tr.read_data !== expected_data)
                $fatal(1,
                    "[FAIL] WSTRB=%b Expected=%08h Actual=%08h",
                    strobe, expected_data, tr.read_data);

            $display("[PASS] WSTRB=%b DATA=%08h",
                     strobe, tr.read_data);

        end

        check_results(33);

        $display("\n========================================");
        $display("RANDOMIZED WSTRB TEST PASSED");
        $display("========================================");

    endtask

endclass

`endif
