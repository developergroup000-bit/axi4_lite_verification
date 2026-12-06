
interface axi_interface(input logic ACLK);

    /* verilator lint_off UNDRIVEN */
    /* verilator lint_off UNUSEDSIGNAL */

    logic ARESETn;

    // Write Address Channel
    logic [31:0] AWADDR;
    logic        AWVALID;
    logic        AWREADY;

    // Write Data Channel
    logic [31:0] WDATA;
    logic [3:0]  WSTRB;
    logic        WVALID;
    logic        WREADY;

    // Write Response Channel
    logic [1:0] BRESP;
    logic       BVALID;
    logic       BREADY;

    // Read Address Channel
    logic [31:0] ARADDR;
    logic        ARVALID;
    logic        ARREADY;

    // Read Data Channel
    logic [31:0] RDATA;
    logic [1:0]  RRESP;
    logic        RVALID;
    logic        RREADY;

    // Previous-cycle stall tracking
    logic aw_stalled, w_stalled, b_stalled;
    logic ar_stalled, r_stalled;

    // Payload captured during stalls
    logic [31:0] prev_awaddr;
    logic [31:0] prev_wdata;
    logic [3:0]  prev_wstrb;
    logic [1:0]  prev_bresp;

    logic [31:0] prev_araddr;
    logic [31:0] prev_rdata;
    logic [1:0]  prev_rresp;
    //==================================================
    // Master Modport
    //==================================================

    modport MASTER (
        input  ACLK,
        output ARESETn,

        output AWADDR,
        output AWVALID,
        input  AWREADY,

        output WDATA,
        output WSTRB,
        output WVALID,
        input  WREADY,

        input  BRESP,
        input  BVALID,
        output BREADY,

        output ARADDR,
        output ARVALID,
        input  ARREADY,

        input  RDATA,
        input  RRESP,
        input  RVALID,
        output RREADY
    );


    //==================================================
    // Slave Modport
    //==================================================

    modport SLAVE (
        input  ACLK,
        input  ARESETn,

        input  AWADDR,
        input  AWVALID,
        output AWREADY,

        input  WDATA,
        input  WSTRB,
        input  WVALID,
        output WREADY,

        output BRESP,
        output BVALID,
        input  BREADY,

        input  ARADDR,
        input  ARVALID,
        output ARREADY,

        output RDATA,
        output RRESP,
        output RVALID,
        input  RREADY
    );


    //==================================================
    // Testbench Modport
    //==================================================

    modport TB (
        input  ACLK,
        output ARESETn,

        output AWADDR,
        output AWVALID,
        input  AWREADY,

        output WDATA,
        output WSTRB,
        output WVALID,
        input  WREADY,

        input  BRESP,
        input  BVALID,
        output BREADY,

        output ARADDR,
        output ARVALID,
        input  ARREADY,

        input  RDATA,
        input  RRESP,
        input  RVALID,
        output RREADY
    );

    //==================================================
    // Clock Usage Check
    //==================================================

    always @(posedge ACLK) begin
        // Reset signal must always be known
        if (ARESETn !== 1'b0 && ARESETn !== 1'b1)
            $fatal(1, "[PROTOCOL ERROR] ARESETn is unknown");

        // Control signals must be known when reset is inactive
        if (ARESETn === 1'b1) begin

            if ((^{AWVALID, AWREADY,
                WVALID,  WREADY,
                BVALID,  BREADY,
                ARVALID, ARREADY,
                RVALID,  RREADY}) === 1'bx)
                $fatal(1, "[PROTOCOL ERROR] Unknown AXI VALID/READY signal");

        end

        if (ARESETn === 1'b0) begin

            aw_stalled <= 1'b0;
            w_stalled  <= 1'b0;
            b_stalled  <= 1'b0;
            ar_stalled <= 1'b0;
            r_stalled  <= 1'b0;

        end
        else begin

            // Detect unknown payloads when VALID is asserted
            if (AWVALID === 1'b1 && (^AWADDR === 1'bx))
                $fatal(1, "[PROTOCOL ERROR] Unknown AWADDR");

            if (WVALID === 1'b1 &&
                ((^WDATA === 1'bx) || (^WSTRB === 1'bx)))
                $fatal(1, "[PROTOCOL ERROR] Unknown WDATA/WSTRB");

            if (BVALID === 1'b1 && (^BRESP === 1'bx))
                $fatal(1, "[PROTOCOL ERROR] Unknown BRESP");

            if (ARVALID === 1'b1 && (^ARADDR === 1'bx))
                $fatal(1, "[PROTOCOL ERROR] Unknown ARADDR");

            if (RVALID === 1'b1 &&
                ((^RDATA === 1'bx) || (^RRESP === 1'bx)))
                $fatal(1, "[PROTOCOL ERROR] Unknown RDATA/RRESP");

            // AW channel: address stability
            if (aw_stalled) begin
                if (AWVALID !== 1'b1 || AWADDR !== prev_awaddr)
                    $fatal(1, "[PROTOCOL ERROR] AW channel changed while stalled");
            end

            // W channel: data and strobe stability
            if (w_stalled) begin
                if (WVALID !== 1'b1 ||
                    WDATA !== prev_wdata ||
                    WSTRB !== prev_wstrb)
                    $fatal(1, "[PROTOCOL ERROR] W channel changed while stalled");
            end

            // B channel: response stability
            if (b_stalled) begin
                if (BVALID !== 1'b1 || BRESP !== prev_bresp)
                    $fatal(1, "[PROTOCOL ERROR] B channel changed while stalled");
            end

            // AR channel: address stability
            if (ar_stalled) begin
                if (ARVALID !== 1'b1 || ARADDR !== prev_araddr)
                    $fatal(1, "[PROTOCOL ERROR] AR channel changed while stalled");
            end

            // R channel: data and response stability
            if (r_stalled) begin
                if (RVALID !== 1'b1 ||
                    RDATA !== prev_rdata ||
                    RRESP !== prev_rresp)
                    $fatal(1, "[PROTOCOL ERROR] R channel changed while stalled");
            end


            // Remember which channels are currently stalled
            aw_stalled <= AWVALID && !AWREADY;
            w_stalled  <= WVALID  && !WREADY;
            b_stalled  <= BVALID  && !BREADY;
            ar_stalled <= ARVALID && !ARREADY;
            r_stalled  <= RVALID  && !RREADY;

            // Capture payloads
            prev_awaddr <= AWADDR;
            prev_wdata  <= WDATA;
            prev_wstrb  <= WSTRB;
            prev_bresp  <= BRESP;

            prev_araddr <= ARADDR;
            prev_rdata  <= RDATA;
            prev_rresp  <= RRESP;

        end
    end
endinterface
