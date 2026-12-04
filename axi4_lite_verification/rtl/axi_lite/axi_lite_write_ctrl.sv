
module axi_lite_write_ctrl #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
    input  logic                      ACLK,
    input  logic                      ARESETn,

    // AXI write address channel
    input  logic [ADDR_WIDTH-1:0]     S_AXI_AWADDR,
    input  logic                      S_AXI_AWVALID,
    output logic                      S_AXI_AWREADY,

    // AXI write data channel
    input  logic [DATA_WIDTH-1:0]     S_AXI_WDATA,
    input  logic [(DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    input  logic                      S_AXI_WVALID,
    output logic                      S_AXI_WREADY,

    // AXI write response channel
    output logic [1:0]                S_AXI_BRESP,
    output logic                      S_AXI_BVALID,
    input  logic                      S_AXI_BREADY,

    // Register-bank write interface
    output logic                      wr_en,
    output logic [ADDR_WIDTH-1:0]     wr_addr,
    output logic [DATA_WIDTH-1:0]     wr_data,
    output logic [(DATA_WIDTH/8)-1:0] wr_strb,
    input  logic                      wr_addr_valid
);

    // AXI response encoding
    localparam logic [1:0] RESP_OKAY   = 2'b00;
    localparam logic [1:0] RESP_SLVERR = 2'b10;

    // Internal buffers
    logic                      aw_captured;
    logic                      w_captured;

    logic [ADDR_WIDTH-1:0]     awaddr_reg;
    logic [DATA_WIDTH-1:0]     wdata_reg;
    logic [(DATA_WIDTH/8)-1:0] wstrb_reg;

    // Accept AW and W independently.
    // Do not accept another transaction while a response is pending.
    always_comb begin
        S_AXI_AWREADY = !aw_captured && !S_AXI_BVALID;
        S_AXI_WREADY  = !w_captured  && !S_AXI_BVALID;
    end

    // Register-bank inputs
    assign wr_addr = awaddr_reg;
    assign wr_data = wdata_reg;
    assign wr_strb = wstrb_reg;

    // Commit when both address and data are available.
    assign wr_en = aw_captured && w_captured && !S_AXI_BVALID;

    // Capture requests and generate the response.
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            aw_captured <= 1'b0;
            w_captured  <= 1'b0;

            awaddr_reg  <= '0;
            wdata_reg   <= '0;
            wstrb_reg   <= '0;

            S_AXI_BVALID <= 1'b0;
            S_AXI_BRESP  <= RESP_OKAY;
        end
        else begin

            // Capture write address independently.
            if (S_AXI_AWVALID && S_AXI_AWREADY) begin
                awaddr_reg  <= S_AXI_AWADDR;
                aw_captured <= 1'b1;
            end

            // Capture write data independently.
            if (S_AXI_WVALID && S_AXI_WREADY) begin
                wdata_reg  <= S_AXI_WDATA;
                wstrb_reg  <= S_AXI_WSTRB;
                w_captured <= 1'b1;
            end

            // Execute write after both pieces are captured.
            if (wr_en) begin
                aw_captured <= 1'b0;
                w_captured  <= 1'b0;

                S_AXI_BVALID <= 1'b1;

                if (wr_addr_valid)
                    S_AXI_BRESP <= RESP_OKAY;
                else
                    S_AXI_BRESP <= RESP_SLVERR;
            end

            // Complete response handshake.
            if (S_AXI_BVALID && S_AXI_BREADY) begin
                S_AXI_BVALID <= 1'b0;
            end
        end
    end

endmodule
