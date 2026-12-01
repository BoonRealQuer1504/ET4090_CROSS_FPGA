module cross_tree_unit (
    input wire clk,
    input wire rst_n,
    input wire [1:0] request_owner,
    output wire [1:0] resource_owner,
    output wire locked,
    input wire  seed_start,
    input wire [4:0] seed_profile,
    input wire [7:0] seed_in_data,
    input wire  seed_in_valid,
    output wire  seed_in_ready,
    output wire [31:0] seed_out_data,
    output wire [9:0] seed_out_leaf,
    output wire [3:0] seed_out_word,
    output wire  seed_out_valid,
    input wire  seed_out_ready,
    output wire  seed_busy,
    output wire  seed_done,
    output wire  seed_error,
    input wire  merkle_start,
    input wire [4:0] merkle_profile,
    input wire [31:0] merkle_in_data,
    input wire  merkle_in_valid,
    output wire  merkle_in_ready,
    output wire [31:0] merkle_out_data,
    output wire [3:0] merkle_out_word,
    output wire  merkle_out_valid,
    input wire  merkle_out_ready,
    output wire  merkle_busy,
    output wire  merkle_done,
    output wire  merkle_error,
    input wire  disclosure_start,
    input wire [1:0] disclosure_op,
    input wire [4:0] disclosure_profile,
    input wire [511:0] disclosure_salt,
    input wire [15:0] disclosure_payload_words,
    input wire  disclosure_challenge_bit,
    input wire  disclosure_challenge_valid,
    output wire  disclosure_challenge_ready,
    input wire [31:0] disclosure_in_data,
    input wire  disclosure_in_valid,
    output wire  disclosure_in_ready,
    output wire [31:0] disclosure_out_data,
    output wire  disclosure_out_valid,
    input wire  disclosure_out_ready,
    output wire [10:0] disclosure_out_node,
    output wire [3:0] disclosure_out_word,
    output wire  disclosure_busy,
    output wire  disclosure_done,
    output wire  disclosure_error,
    output wire [10:0] disclosure_published_count
);

wire  mem_wr_valid;

wire  mem_wr_ready;

wire  mem_wr_bank;

wire [10:0] mem_wr_node;

wire [3:0] mem_wr_word;

wire [31:0] mem_wr_data;

wire  mem_wr_error;

wire  mem_rd_valid;

wire  mem_rd_ready;

wire  mem_rd_bank;

wire [10:0] mem_rd_node;

wire [3:0] mem_rd_word;

wire  mem_rsp_valid;

wire  mem_rsp_ready;

wire [31:0] mem_rsp_data;

wire  mem_rsp_error;

wire  shake_start;

wire  shake_mode;

wire [15:0] shake_msg_len;

wire [15:0] shake_out_len;

wire [15:0] shake_dsc;

wire [7:0] shake_in_data;

wire  shake_in_valid;

wire  shake_in_ready;

wire [7:0] shake_out_data;

wire  shake_out_valid;

wire  shake_out_ready;

wire  shake_busy;

wire  shake_done;

wire  shake_error;

cross_tree_fabric u_fabric (
    .clk(clk),
    .rst_n(rst_n),
    .request_owner(request_owner),
    .resource_owner(resource_owner),
    .locked(locked),
    .seed_start(seed_start),
    .seed_profile(seed_profile),
    .seed_in_data(seed_in_data),
    .seed_in_valid(seed_in_valid),
    .seed_in_ready(seed_in_ready),
    .seed_out_data(seed_out_data),
    .seed_out_leaf(seed_out_leaf),
    .seed_out_word(seed_out_word),
    .seed_out_valid(seed_out_valid),
    .seed_out_ready(seed_out_ready),
    .seed_busy(seed_busy),
    .seed_done(seed_done),
    .seed_error(seed_error),
    .merkle_start(merkle_start),
    .merkle_profile(merkle_profile),
    .merkle_in_data(merkle_in_data),
    .merkle_in_valid(merkle_in_valid),
    .merkle_in_ready(merkle_in_ready),
    .merkle_out_data(merkle_out_data),
    .merkle_out_word(merkle_out_word),
    .merkle_out_valid(merkle_out_valid),
    .merkle_out_ready(merkle_out_ready),
    .merkle_busy(merkle_busy),
    .merkle_done(merkle_done),
    .merkle_error(merkle_error),
    .disclosure_start(disclosure_start),
    .disclosure_op(disclosure_op),
    .disclosure_profile(disclosure_profile),
    .disclosure_salt(disclosure_salt),
    .disclosure_payload_words(disclosure_payload_words),
    .disclosure_challenge_bit(disclosure_challenge_bit),
    .disclosure_challenge_valid(disclosure_challenge_valid),
    .disclosure_challenge_ready(disclosure_challenge_ready),
    .disclosure_in_data(disclosure_in_data),
    .disclosure_in_valid(disclosure_in_valid),
    .disclosure_in_ready(disclosure_in_ready),
    .disclosure_out_data(disclosure_out_data),
    .disclosure_out_valid(disclosure_out_valid),
    .disclosure_out_ready(disclosure_out_ready),
    .disclosure_out_node(disclosure_out_node),
    .disclosure_out_word(disclosure_out_word),
    .disclosure_busy(disclosure_busy),
    .disclosure_done(disclosure_done),
    .disclosure_error(disclosure_error),
    .disclosure_published_count(disclosure_published_count),
    .mem_wr_valid(mem_wr_valid),
    .mem_wr_ready(mem_wr_ready),
    .mem_wr_bank(mem_wr_bank),
    .mem_wr_node(mem_wr_node),
    .mem_wr_word(mem_wr_word),
    .mem_wr_data(mem_wr_data),
    .mem_wr_error(mem_wr_error),
    .mem_rd_valid(mem_rd_valid),
    .mem_rd_ready(mem_rd_ready),
    .mem_rd_bank(mem_rd_bank),
    .mem_rd_node(mem_rd_node),
    .mem_rd_word(mem_rd_word),
    .mem_rsp_valid(mem_rsp_valid),
    .mem_rsp_ready(mem_rsp_ready),
    .mem_rsp_data(mem_rsp_data),
    .mem_rsp_error(mem_rsp_error),
    .shake_start(shake_start),
    .shake_mode(shake_mode),
    .shake_msg_len(shake_msg_len),
    .shake_out_len(shake_out_len),
    .shake_dsc(shake_dsc),
    .shake_in_data(shake_in_data),
    .shake_in_valid(shake_in_valid),
    .shake_in_ready(shake_in_ready),
    .shake_out_data(shake_out_data),
    .shake_out_valid(shake_out_valid),
    .shake_out_ready(shake_out_ready),
    .shake_busy(shake_busy),
    .shake_done(shake_done),
    .shake_error(shake_error)
);

cross_tree_memory u_memory (
    .clk(clk),
    .rst_n(rst_n),
    .wr_valid(mem_wr_valid),
    .wr_ready(mem_wr_ready),
    .wr_bank(mem_wr_bank),
    .wr_node(mem_wr_node),
    .wr_word(mem_wr_word),
    .wr_data(mem_wr_data),
    .wr_error(mem_wr_error),
    .rd_valid(mem_rd_valid),
    .rd_ready(mem_rd_ready),
    .rd_bank(mem_rd_bank),
    .rd_node(mem_rd_node),
    .rd_word(mem_rd_word),
    .rsp_valid(mem_rsp_valid),
    .rsp_ready(mem_rsp_ready),
    .rsp_data(mem_rsp_data),
    .rsp_error(mem_rsp_error)
);

cross_shake_dsc u_shake (
    .clk(clk),
    .rst_n(rst_n),
    .start(shake_start),
    .mode_shake256(shake_mode),
    .msg_len(shake_msg_len),
    .out_len(shake_out_len),
    .dsc(shake_dsc),
    .in_data(shake_in_data),
    .in_valid(shake_in_valid),
    .in_ready(shake_in_ready),
    .out_data(shake_out_data),
    .out_valid(shake_out_valid),
    .out_ready(shake_out_ready),
    .busy(shake_busy),
    .done(shake_done),
    .error(shake_error)
);

endmodule
