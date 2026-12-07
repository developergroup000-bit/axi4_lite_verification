module axi_protocol_sva (
    input logic        ACLK,
    input logic        ARESETn,

    // Write Address Channel
    input logic [31:0] AWADDR,
    input logic        AWVALID,
    input logic        AWREADY,

    // Write Data Channel
    input logic [31:0] WDATA,
    input logic [3:0]  WSTRB,
    input logic        WVALID,
    input logic        WREADY,

    // Write Response Channel
    input logic [1:0]  BRESP,
    input logic        BVALID,
    input logic        BREADY,

    // Read Address Channel
    input logic [31:0] ARADDR,
    input logic        ARVALID,
    input logic        ARREADY,

    // Read Data Channel
    input logic [31:0] RDATA,
    input logic [1:0]  RRESP,
    input logic        RVALID,
    input logic        RREADY
);

    default clocking axi_cb @(posedge ACLK);
    endclocking

    // AW: VALID and address must remain stable during backpressure.
    property p_aw_stable_when_stalled;
        disable iff (!ARESETn)
        (AWVALID && !AWREADY)
        |=> (AWVALID && $stable(AWADDR));
    endproperty

    // W: VALID, data and strobe must remain stable during backpressure.
    property p_w_stable_when_stalled;
        disable iff (!ARESETn)
        (WVALID && !WREADY)
        |=> (WVALID && $stable({WDATA, WSTRB}));
    endproperty

    // B: VALID and response must remain stable during backpressure.
    property p_b_stable_when_stalled;
        disable iff (!ARESETn)
        (BVALID && !BREADY)
        |=> (BVALID && $stable(BRESP));
    endproperty

    // AR: VALID and address must remain stable during backpressure.
    property p_ar_stable_when_stalled;
        disable iff (!ARESETn)
        (ARVALID && !ARREADY)
        |=> (ARVALID && $stable(ARADDR));
    endproperty

    // R: VALID, data and response must remain stable during backpressure.
    property p_r_stable_when_stalled;
        disable iff (!ARESETn)
        (RVALID && !RREADY)
        |=> (RVALID && $stable({RDATA, RRESP}));
    endproperty

    // Assertion instances
    a_aw_stable_when_stalled:
        assert property (p_aw_stable_when_stalled)
        else $fatal(1, "[SVA ERROR] AW channel stability violation");

    a_w_stable_when_stalled:
        assert property (p_w_stable_when_stalled)
        else $fatal(1, "[SVA ERROR] W channel stability violation");

    a_b_stable_when_stalled:
        assert property (p_b_stable_when_stalled)
        else $fatal(1, "[SVA ERROR] B channel stability violation");

    a_ar_stable_when_stalled:
        assert property (p_ar_stable_when_stalled)
        else $fatal(1, "[SVA ERROR] AR channel stability violation");

    a_r_stable_when_stalled:
        assert property (p_r_stable_when_stalled)
        else $fatal(1, "[SVA ERROR] R channel stability violation");

endmodule
