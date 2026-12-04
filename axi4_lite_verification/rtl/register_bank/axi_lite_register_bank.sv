
module axi_lite_register_bank #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32,
    parameter int NUM_REGS   = 16
) (
    // Clock and reset
    input  logic                      clk,
    input  logic                      resetn,

    // Write interface
    input  logic                      wr_en,
    input  logic [ADDR_WIDTH-1:0]     wr_addr,
    input  logic [DATA_WIDTH-1:0]     wr_data,
    input  logic [(DATA_WIDTH/8)-1:0] wr_strb,
    output logic                      wr_addr_valid,

    // Read interface
    input  logic [ADDR_WIDTH-1:0]     rd_addr,
    output logic [DATA_WIDTH-1:0]     rd_data,
    output logic                      rd_addr_valid
);

    // --------------------------------------------------
    // Local parameters
    // --------------------------------------------------

    localparam int BYTE_LANES = DATA_WIDTH / 8;

    // --------------------------------------------------
    // Register storage
    // --------------------------------------------------

    logic [DATA_WIDTH-1:0] registers [0:NUM_REGS-1];

    // --------------------------------------------------
    // Internal address indices
    // --------------------------------------------------

    integer unsigned wr_index;
    integer unsigned rd_index;

    // --------------------------------------------------
    // Address decoding and read-data selection
    // --------------------------------------------------

    always_comb begin

        // Calculate register indices
        wr_index = wr_addr / BYTE_LANES;
        rd_index = rd_addr / BYTE_LANES;

        // Default outputs
        wr_addr_valid = 1'b0;
        rd_addr_valid = 1'b0;
        rd_data       = '0;

        // Validate write address
        if (((wr_addr % BYTE_LANES) == 0) &&
            (wr_index < NUM_REGS)) begin

            wr_addr_valid = 1'b1;

        end

        // Validate read address and select data
        if (((rd_addr % BYTE_LANES) == 0) &&
            (rd_index < NUM_REGS)) begin

            rd_addr_valid = 1'b1;
            rd_data       = registers[rd_index];

        end

    end

    // --------------------------------------------------
    // Sequential register write and reset
    // --------------------------------------------------

    always_ff @(posedge clk or negedge resetn) begin

        if (!resetn) begin

            // Reset all registers
            for (int i = 0; i < NUM_REGS; i++) begin
                registers[i] <= '0;
            end

        end
        else if (wr_en && wr_addr_valid) begin

            // Update only the selected register and byte lanes
            for (int i = 0; i < NUM_REGS; i++) begin

                if (wr_index == i) begin

                    for (int byte_idx = 0;
                         byte_idx < BYTE_LANES;
                         byte_idx++) begin

                        if (wr_strb[byte_idx]) begin

                            registers[i][(byte_idx * 8) +: 8]
                                <= wr_data[(byte_idx * 8) +: 8];

                        end

                    end

                end

            end

        end

    end

endmodule
