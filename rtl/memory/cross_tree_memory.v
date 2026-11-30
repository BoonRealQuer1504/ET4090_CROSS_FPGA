module cross_tree_memory #(
    parameter MAX_NODES = 1663
)(
    input wire clk,
    input wire rst_n,

    // Write request
    input wire wr_valid,
    output wire wr_ready,
    input wire wr_bank,
    input wire [10:0] wr_node,
    input wire [3:0] wr_word,
    input wire [31:0] wr_data,
    output reg wr_error,

    // Read request
    input wire rd_valid,
    output wire rd_ready,
    input wire rd_bank,
    input wire [10:0] rd_node,
    input wire [3:0] rd_word,

    // Read response
    output reg rsp_valid,
    input wire rsp_ready,
    output wire [31:0] rsp_data,
    output reg rsp_error
);

    localparam SEED_DEPTH = MAX_NODES * 8;
    localparam HASH_DEPTH = MAX_NODES * 16;

    // Address validation
    wire wr_ok;
    wire rd_ok;

    assign wr_ok = (wr_node < MAX_NODES)
                 && (wr_bank || !wr_word[3]);

    assign rd_ok = (rd_node < MAX_NODES)
                 && (rd_bank || !rd_word[3]);

    // Address generation
    wire [13:0] seed_wr_addr;
    wire [13:0] seed_rd_addr;
    wire [14:0] hash_wr_addr;
    wire [14:0] hash_rd_addr;

    assign seed_wr_addr = {wr_node, wr_word[2:0]};
    assign seed_rd_addr = {rd_node, rd_word[2:0]};

    assign hash_wr_addr = {wr_node, wr_word};
    assign hash_rd_addr = {rd_node, rd_word};

    // Ready/valid and collision handling
    wire wr_fire;
    wire rd_fire;
    wire collision;

    assign wr_ready = rst_n;
    assign wr_fire = wr_valid && wr_ready;

    assign collision =
        wr_fire && wr_ok && rd_ok &&
        (wr_bank == rd_bank) &&
        (wr_node == rd_node) &&
        (wr_word == rd_word);

    assign rd_ready =
        rst_n &&
        (!rsp_valid || rsp_ready) &&
        !collision;

    assign rd_fire = rd_valid && rd_ready;

    // RAM outputs
    wire [31:0] seed_q;
    wire [31:0] hash_q;

    cross_sdp_ram #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(14),
        .DEPTH(SEED_DEPTH)
    ) u_seed_ram (
        .clk(clk),
        .wr_en(wr_fire && wr_ok && !wr_bank),
        .wr_addr(seed_wr_addr),
        .wr_data(wr_data),
        .rd_en(rd_fire && rd_ok && !rd_bank),
        .rd_addr(seed_rd_addr),
        .rd_data(seed_q)
    );

    cross_sdp_ram #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(15),
        .DEPTH(HASH_DEPTH)
    ) u_hash_ram (
        .clk(clk),
        .wr_en(wr_fire && wr_ok && wr_bank),
        .wr_addr(hash_wr_addr),
        .wr_data(wr_data),
        .rd_en(rd_fire && rd_ok && rd_bank),
        .rd_addr(hash_rd_addr),
        .rd_data(hash_q)
    );

    // Remember which bank produced the response
    reg rsp_bank;

    assign rsp_data =
        (!rsp_valid || rsp_error) ? 32'd0 :
        rsp_bank ? hash_q : seed_q;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_error  <= 1'b0;
            rsp_valid <= 1'b0;
            rsp_error <= 1'b0;
            rsp_bank  <= 1'b0;
        end else begin

            wr_error <= wr_fire && !wr_ok;

            if (rd_fire) begin
                rsp_valid <= 1'b1;
                rsp_error <= !rd_ok;
                rsp_bank  <= rd_bank;
            end else if (rsp_ready) begin
                rsp_valid <= 1'b0;
                rsp_error <= 1'b0;
            end
        end
    end

endmodule
