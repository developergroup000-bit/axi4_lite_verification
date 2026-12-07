module tb_axi_protocol_sva;

    logic ACLK = 0;
    logic ARESETn = 0;

    logic [31:0] AWADDR = 0;
    logic AWVALID = 0, AWREADY = 0;

    logic [31:0] WDATA = 0;
    logic [3:0] WSTRB = 0;
    logic WVALID = 0, WREADY = 0;

    logic [1:0] BRESP = 0;
    logic BVALID = 0, BREADY = 0;

    logic [31:0] ARADDR = 0;
    logic ARVALID = 0, ARREADY = 0;

    logic [31:0] RDATA = 0;
    logic [1:0] RRESP = 0;
    logic RVALID = 0, RREADY = 0;

    string test_name;

    always #5 ACLK = ~ACLK;

    axi_protocol_sva sva_checker (
        .ACLK(ACLK),
        .ARESETn(ARESETn),

        .AWADDR(AWADDR),
        .AWVALID(AWVALID),
        .AWREADY(AWREADY),

        .WDATA(WDATA),
        .WSTRB(WSTRB),
        .WVALID(WVALID),
        .WREADY(WREADY),

        .BRESP(BRESP),
        .BVALID(BVALID),
        .BREADY(BREADY),

        .ARADDR(ARADDR),
        .ARVALID(ARVALID),
        .ARREADY(ARREADY),

        .RDATA(RDATA),
        .RRESP(RRESP),
        .RVALID(RVALID),
        .RREADY(RREADY)
    );

    task automatic positive_test;
        begin
            // AW legal backpressure
            @(negedge ACLK);
            AWVALID = 1;
            AWADDR = 32'h10;
            repeat (3) @(negedge ACLK);
            AWREADY = 1;
            @(negedge ACLK);
            AWVALID = 0;
            AWREADY = 0;

            // W legal backpressure
            WVALID = 1;
            WDATA = 32'h12345678;
            WSTRB = 4'b1111;
            repeat (3) @(negedge ACLK);
            WREADY = 1;
            @(negedge ACLK);
            WVALID = 0;
            WREADY = 0;

            // B legal backpressure
            BVALID = 1;
            BRESP = 2'b00;
            repeat (3) @(negedge ACLK);
            BREADY = 1;
            @(negedge ACLK);
            BVALID = 0;
            BREADY = 0;

            // AR legal backpressure
            ARVALID = 1;
            ARADDR = 32'h20;
            repeat (3) @(negedge ACLK);
            ARREADY = 1;
            @(negedge ACLK);
            ARVALID = 0;
            ARREADY = 0;

            // R legal backpressure
            RVALID = 1;
            RDATA = 32'h87654321;
            RRESP = 2'b00;
            repeat (3) @(negedge ACLK);
            RREADY = 1;
            @(negedge ACLK);
            RVALID = 0;
            RREADY = 0;

            repeat (2) @(negedge ACLK);

            $display("[PASS] All five AXI channels handled legal backpressure");
        end
    endtask

    task automatic negative_test;
        begin
            @(negedge ACLK);

            case (test_name)

                "AW": begin
                    AWVALID = 1;
                    AWREADY = 0;
                    AWADDR = 32'h10;

                    @(negedge ACLK);
                    AWADDR = 32'h20;
                end

                "W": begin
                    WVALID = 1;
                    WREADY = 0;
                    WDATA = 32'h12345678;
                    WSTRB = 4'b1111;

                    @(negedge ACLK);
                    WDATA = 32'h87654321;
                end

                "B": begin
                    BVALID = 1;
                    BREADY = 0;
                    BRESP = 2'b00;

                    @(negedge ACLK);
                    BRESP = 2'b10;
                end

                "AR": begin
                    ARVALID = 1;
                    ARREADY = 0;
                    ARADDR = 32'h10;

                    @(negedge ACLK);
                    ARADDR = 32'h20;
                end

                "R": begin
                    RVALID = 1;
                    RREADY = 0;
                    RDATA = 32'h12345678;
                    RRESP = 2'b00;

                    @(negedge ACLK);
                    RDATA = 32'h87654321;
                end

                default: begin
                    $fatal(1, "[ERROR] Unknown SVA test: %s", test_name);
                end

            endcase

            repeat (2) @(negedge ACLK);

            $display("[ERROR] %s violation was not detected", test_name);
            $finish;
        end
    endtask

    initial begin
        test_name = "POSITIVE";
        void'($value$plusargs("TEST=%s", test_name));

        repeat (2) @(negedge ACLK);
        ARESETn = 1;

        if (test_name == "POSITIVE")
            positive_test();
        else
            negative_test();

        if (test_name == "POSITIVE")
            $finish;
    end

endmodule
