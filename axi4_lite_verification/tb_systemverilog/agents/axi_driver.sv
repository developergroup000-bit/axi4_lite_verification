
`include "tb_systemverilog/agents/axi_transaction.sv"

class axi_driver;

    virtual axi_interface vif;

    // Configurable response backpressure delays
    integer bready_delay_cycles;
    integer rready_delay_cycles;

    // Constructor
    function new(virtual axi_interface vif_arg);
        this.vif = vif_arg;

        bready_delay_cycles = 0;
        rready_delay_cycles = 0;
    endfunction

    // Configure response backpressure
    task automatic set_backpressure(
        input integer b_delay,
        input integer r_delay
    );

        if (b_delay < 0 || r_delay < 0)
            $fatal(1, "[DRIVER] Backpressure delay cannot be negative");

        bready_delay_cycles = b_delay;
        rready_delay_cycles = r_delay;

        $display("[DRIVER] BREADY delay = %0d cycles", b_delay);
        $display("[DRIVER] RREADY delay = %0d cycles", r_delay);

    endtask

    // Initialize all master-driven signals
    task automatic initialize();

        vif.ARESETn = 0;

        vif.AWADDR  = 0;
        vif.AWVALID = 0;

        vif.WDATA   = 0;
        vif.WSTRB   = 0;
        vif.WVALID  = 0;

        vif.BREADY  = 0;

        vif.ARADDR  = 0;
        vif.ARVALID = 0;

        vif.RREADY  = 0;

    endtask

    // Release reset
    task automatic release_reset();

        repeat (2) @(negedge vif.ACLK);

        vif.ARESETn = 1;

        @(negedge vif.ACLK);

    endtask

    // AXI4-Lite WRITE transaction
    task automatic write_transaction(axi_transaction tr);

        $display("\n[DRIVER] Starting WRITE");
        $display("[DRIVER] Address = %h", tr.addr);
        $display("[DRIVER] Data    = %h", tr.data);
        $display("[DRIVER] Strobe  = %b", tr.strb);

        // AW and W channels operate independently
        fork

            begin
                // Write address channel
                @(negedge vif.ACLK);

                vif.AWADDR  = tr.addr;
                vif.AWVALID = 1;

                do begin
                    @(posedge vif.ACLK);
                end while (vif.AWREADY !== 1'b1);

                @(negedge vif.ACLK);

                vif.AWVALID = 0;
            end

            begin
                // Write data channel
                @(negedge vif.ACLK);

                vif.WDATA  = tr.data;
                vif.WSTRB  = tr.strb;
                vif.WVALID = 1;

                do begin
                    @(posedge vif.ACLK);
                end while (vif.WREADY !== 1'b1);

                @(negedge vif.ACLK);

                vif.WVALID = 0;
            end

        join

        // Write response channel
        // Keep BREADY low until BVALID is asserted
        do begin
            @(posedge vif.ACLK);
        end while (vif.BVALID !== 1'b1);

        // Apply configured backpressure
        repeat (bready_delay_cycles)
            @(negedge vif.ACLK);

        // Accept write response
        @(negedge vif.ACLK);
        vif.BREADY = 1;

        do begin
            @(posedge vif.ACLK);
        end while (vif.BVALID !== 1'b1);

        tr.resp = vif.BRESP;

        @(negedge vif.ACLK);
        vif.BREADY = 0;

        $display("[DRIVER] WRITE completed");
        $display("[DRIVER] BRESP = %b", tr.resp);

    endtask

    // AXI4-Lite READ transaction
    task automatic read_transaction(axi_transaction tr);

        $display("\n[DRIVER] Starting READ");
        $display("[DRIVER] Address = %h", tr.addr);

        // Read address channel
        @(negedge vif.ACLK);

        vif.ARADDR  = tr.addr;
        vif.ARVALID = 1;

        do begin
            @(posedge vif.ACLK);
        end while (vif.ARREADY !== 1'b1);

        @(negedge vif.ACLK);

        vif.ARVALID = 0;

        // Read response channel
        // Keep RREADY low until RVALID is asserted
        do begin
            @(posedge vif.ACLK);
        end while (vif.RVALID !== 1'b1);

        // Apply configured backpressure
        repeat (rready_delay_cycles)
            @(negedge vif.ACLK);

        // Accept read response
        @(negedge vif.ACLK);
        vif.RREADY = 1;

        do begin
            @(posedge vif.ACLK);
        end while (vif.RVALID !== 1'b1);

        tr.read_data = vif.RDATA;
        tr.resp      = vif.RRESP;

        @(negedge vif.ACLK);
        vif.RREADY = 0;

        $display("[DRIVER] READ completed");
        $display("[DRIVER] RDATA = %h", tr.read_data);
        $display("[DRIVER] RRESP = %b", tr.resp);

    endtask

endclass
