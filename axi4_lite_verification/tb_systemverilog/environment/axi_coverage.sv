
`ifndef AXI_COVERAGE_SV
`define AXI_COVERAGE_SV

`include "tb_systemverilog/agents/axi_transaction.sv"

class axi_coverage;

    integer read_count;
    integer write_count;

    integer valid_addr_count;
    integer unaligned_addr_count;
    integer out_of_range_count;

    // Operation x Address cross coverage
    integer read_valid_count;
    integer read_unaligned_count;
    integer read_out_of_range_count;

    integer write_valid_count;
    integer write_unaligned_count;
    integer write_out_of_range_count;

    integer full_strobe_count;
    integer zero_strobe_count;
    integer partial_strobe_count;

    integer byte_lane_count [0:3];
    // WSTRB x Byte Lane cross coverage
    integer strobe_lane_count [0:15][0:3];
    integer strobe_value_count [0:15];
    // READ response coverage
    integer read_resp_count [0:3];

    // WRITE response coverage
    integer write_resp_count [0:3];
    bit coverage_complete;

    function new();

        read_count = 0;
        write_count = 0;

        valid_addr_count = 0;
        unaligned_addr_count = 0;
        out_of_range_count = 0;

        read_valid_count = 0;
        read_unaligned_count = 0;
        read_out_of_range_count = 0;

        write_valid_count = 0;
        write_unaligned_count = 0;
        write_out_of_range_count = 0;

        full_strobe_count = 0;
        zero_strobe_count = 0;
        partial_strobe_count = 0;

        for (integer i = 0; i < 4; i = i + 1)
            byte_lane_count[i] = 0;

        for (integer i = 0; i < 16; i = i + 1)
            strobe_value_count[i] = 0;

        for (integer i = 0; i < 16; i = i + 1) begin
            for (integer j = 0; j < 4; j = j + 1) begin
                strobe_lane_count[i][j] = 0;
            end
        end

        for (integer i = 0; i < 4; i = i + 1) begin
            read_resp_count[i] = 0;
            write_resp_count[i] = 0;
        end

    endfunction


    function void sample(axi_transaction tr);

        // Operation coverage
        if (tr.operation == axi_transaction::WRITE)
            write_count++;
        else
            read_count++;

        // Address and cross coverage
        if (tr.addr[1:0] != 2'b00) begin

            unaligned_addr_count++;

            if (tr.operation == axi_transaction::WRITE)
                write_unaligned_count++;
            else
                read_unaligned_count++;

        end
        else if (tr.addr > 32'h0000003C) begin

            out_of_range_count++;

            if (tr.operation == axi_transaction::WRITE)
                write_out_of_range_count++;
            else
                read_out_of_range_count++;

        end
        else begin

            valid_addr_count++;

            if (tr.operation == axi_transaction::WRITE)
                write_valid_count++;
            else
                read_valid_count++;

        end

        // Strobe coverage: WRITE transactions only
        if (tr.operation == axi_transaction::WRITE) begin

            strobe_value_count[tr.strb]++;

            case (tr.strb)

                4'b1111: full_strobe_count++;
                4'b0000: zero_strobe_count++;

                default: partial_strobe_count++;

            endcase

            for (integer i = 0; i < 4; i = i + 1) begin
                if (tr.strb[i]) begin
                    byte_lane_count[i]++;
                    // WSTRB x Byte Lane cross coverage
                    strobe_lane_count[tr.strb][i]++;
                end
            end
        end

        if (tr.operation == axi_transaction::WRITE) begin

            // WRITE response coverage
            write_resp_count[tr.resp]++;
            // Keep all existing strobe coverage code here
        end

        else begin
            // READ response coverage
            read_resp_count[tr.resp]++;
        end

    endfunction


    function bit check_coverage();

        coverage_complete = 1'b1;

        // Operation coverage
        if (read_count == 0 || write_count == 0)
            coverage_complete = 1'b0;

        // Address coverage
        if (valid_addr_count == 0 ||
            unaligned_addr_count == 0 ||
            out_of_range_count == 0)
            coverage_complete = 1'b0;

        // Operation x Address cross coverage
        if (read_valid_count == 0 ||
            read_unaligned_count == 0 ||
            read_out_of_range_count == 0 ||
            write_valid_count == 0 ||
            write_unaligned_count == 0 ||
            write_out_of_range_count == 0)
            coverage_complete = 1'b0;

        // All 16 WSTRB combinations
        for (integer i = 0; i < 16; i = i + 1) begin
            if (strobe_value_count[i] == 0)
                coverage_complete = 1'b0;
        end

        // All four byte lanes
        for (integer i = 0; i < 4; i = i + 1) begin
            if (byte_lane_count[i] == 0)
                coverage_complete = 1'b0;
        end

        // READ response coverage
        if (read_resp_count[0] == 0 ||
            read_resp_count[2] == 0)
            coverage_complete = 1'b0;

        // WRITE response coverage
        if (write_resp_count[0] == 0 ||
            write_resp_count[2] == 0)
            coverage_complete = 1'b0;

        return coverage_complete;

    endfunction


    function void export_coverage();

        string filename;
        integer fd;

        // Export only when a filename is supplied by the regression script.
        if (!$value$plusargs("COVERAGE_FILE=%s", filename))
            return;

        fd = $fopen(filename, "w");

        if (fd == 0) begin
            $error("[ERROR] Cannot create coverage file: %s", filename);
            return;
        end

        // Operation coverage
        $fdisplay(fd, "read_count,%0d", read_count);
        $fdisplay(fd, "write_count,%0d", write_count);

        // Address coverage
        $fdisplay(fd, "valid_addr_count,%0d", valid_addr_count);
        $fdisplay(fd, "unaligned_addr_count,%0d", unaligned_addr_count);
        $fdisplay(fd, "out_of_range_count,%0d", out_of_range_count);

        // Operation x Address cross coverage
        $fdisplay(fd, "read_valid_count,%0d", read_valid_count);
        $fdisplay(fd, "read_unaligned_count,%0d", read_unaligned_count);
        $fdisplay(fd, "read_out_of_range_count,%0d", read_out_of_range_count);

        $fdisplay(fd, "write_valid_count,%0d", write_valid_count);
        $fdisplay(fd, "write_unaligned_count,%0d", write_unaligned_count);
        $fdisplay(fd, "write_out_of_range_count,%0d", write_out_of_range_count);

        // Strobe category coverage
        $fdisplay(fd, "full_strobe_count,%0d", full_strobe_count);
        $fdisplay(fd, "zero_strobe_count,%0d", zero_strobe_count);
        $fdisplay(fd, "partial_strobe_count,%0d", partial_strobe_count);

        // Byte lane coverage
        for (integer i = 0; i < 4; i = i + 1)
            $fdisplay(fd, "byte_lane_%0d,%0d", i, byte_lane_count[i]);

        // Individual WSTRB coverage
        for (integer i = 0; i < 16; i = i + 1)
            $fdisplay(fd, "strobe_%0d,%0d", i, strobe_value_count[i]);

        // WSTRB x Byte Lane cross coverage
        for (integer i = 0; i < 16; i = i + 1) begin
            for (integer j = 0; j < 4; j = j + 1) begin
                $fdisplay(fd, "strobe_lane_%0d_%0d,%0d",
                    i, j, strobe_lane_count[i][j]);
            end
        end

        // READ response coverage
        for (integer i = 0; i < 4; i = i + 1)
            $fdisplay(fd, "read_resp_%0d,%0d", i, read_resp_count[i]);

        // WRITE response coverage
        for (integer i = 0; i < 4; i = i + 1)
            $fdisplay(fd, "write_resp_%0d,%0d", i, write_resp_count[i]);

        $fclose(fd);

        $display("[INFO] Coverage exported: %s", filename);

    endfunction


    function void report();

        integer total;
        export_coverage();
        total = read_count + write_count;

        $display("");
        $display("========================================");
        $display("       FUNCTIONAL COVERAGE REPORT");
        $display("========================================");

        $display("Total Transactions : %0d", total);

        $display("");
        $display("Operation Coverage:");
        $display("READ  : %0d", read_count);
        $display("WRITE : %0d", write_count);

        $display("");
        $display("Address Coverage:");
        $display("Valid       : %0d", valid_addr_count);
        $display("Unaligned   : %0d", unaligned_addr_count);
        $display("Out of Range: %0d", out_of_range_count);

        $display("");
        $display("Operation x Address Cross Coverage:");

        $display("READ  x Valid       : %0d", read_valid_count);
        $display("READ  x Unaligned   : %0d", read_unaligned_count);
        $display("READ  x Out of Range: %0d", read_out_of_range_count);

        $display("WRITE x Valid       : %0d", write_valid_count);
        $display("WRITE x Unaligned   : %0d", write_unaligned_count);
        $display("WRITE x Out of Range: %0d", write_out_of_range_count);

        $display("");
        $display("Write Strobe Coverage:");
        $display("Full Strobe    : %0d", full_strobe_count);
        $display("Zero Strobe    : %0d", zero_strobe_count);
        $display("Partial Strobe : %0d", partial_strobe_count);

        $display("");
        $display("Individual Byte Lane Coverage:");

        for (integer i = 0; i < 4; i = i + 1)
            $display("Byte Lane %0d : %0d", i, byte_lane_count[i]);

        $display("");
        $display("Individual WSTRB Combination Coverage:");

        for (integer i = 0; i < 16; i = i + 1)
            $display("WSTRB %04b : %0d", i, strobe_value_count[i]);

        $display("");
        $display("WSTRB x Byte Lane Cross Coverage:");

        for (integer i = 0; i < 16; i = i + 1) begin

            $display("WSTRB %04b | L0=%0d L1=%0d L2=%0d L3=%0d",
                i,
                strobe_lane_count[i][0],
                strobe_lane_count[i][1],
                strobe_lane_count[i][2],
                strobe_lane_count[i][3]
            );

        end

        $display("========================================");

        $display("");
        $display("READ Response Coverage:");

        $display("OKAY   (00): %0d", read_resp_count[0]);
        $display("EXOKAY (01): %0d", read_resp_count[1]);
        $display("SLVERR (10): %0d", read_resp_count[2]);
        $display("DECERR (11): %0d", read_resp_count[3]);

        $display("");
        $display("WRITE Response Coverage:");

        $display("OKAY   (00): %0d", write_resp_count[0]);
        $display("EXOKAY (01): %0d", write_resp_count[1]);
        $display("SLVERR (10): %0d", write_resp_count[2]);
        $display("DECERR (11): %0d", write_resp_count[3]);

        $display("");
        $display("========================================");
        $display("         COVERAGE CLOSURE STATUS");
        $display("========================================");

        if (check_coverage())
            $display("[PASS] COVERAGE COMPLETE");
        else
            $display("[FAIL] COVERAGE INCOMPLETE");

        $display("========================================");

    endfunction

endclass

`endif
