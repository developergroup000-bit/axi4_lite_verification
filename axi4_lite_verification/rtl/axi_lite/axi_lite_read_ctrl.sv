
module axi_lite_read_ctrl #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
    input  logic                  ACLK,
    input  logic                  ARESETn,

    // AXI read address channel
    input  logic [ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input  logic                  S_AXI_ARVALID,
    output logic                  S_AXI_ARREADY,

    // AXI read data channel
    output logic [DATA_WIDTH-1:0] S_AXI_RDATA,
    output logic [1:0]            S_AXI_RRESP,
    output logic                  S_AXI_RVALID,
    input  logic                  S_AXI_RREADY,

    // Register-bank read interface
    output logic [ADDR_WIDTH-1:0] rd_addr,
    input  logic [DATA_WIDTH-1:0] rd_data,
    input  logic                  rd_addr_valid
);

    // AXI response encoding
    localparam logic [1:0] RESP_OKAY   = 2'b00;
    localparam logic [1:0] RESP_SLVERR = 2'b10;

    // Internal read response registers
    logic [DATA_WIDTH-1:0] rdata_reg;
    logic [1:0]            rresp_reg;

    // The register bank sees the incoming address directly.
    assign rd_addr = S_AXI_ARADDR;

    // Accept a new read address when no response is pending.
    assign S_AXI_ARREADY = !S_AXI_RVALID;

    // Drive AXI read response from registered values.
    assign S_AXI_RDATA = rdata_reg;
    assign S_AXI_RRESP = rresp_reg;

    // Capture read data and generate response.
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            rdata_reg    <= '0;
            rresp_reg    <= RESP_OKAY;
            S_AXI_RVALID <= 1'b0;
        end
        else begin

            // Accept a read transaction.
            if (S_AXI_ARVALID && S_AXI_ARREADY) begin

                // Capture data only for a valid address.
                if (rd_addr_valid) begin
                    rdata_reg <= rd_data;
                    rresp_reg <= RESP_OKAY;
                end
                else begin
                    rdata_reg <= '0;
                    rresp_reg <= RESP_SLVERR;
                end

                S_AXI_RVALID <= 1'b1;
            end

            // Complete the read response handshake.
            if (S_AXI_RVALID && S_AXI_RREADY) begin
                S_AXI_RVALID <= 1'b0;
            end
        end
    end

endmodule
