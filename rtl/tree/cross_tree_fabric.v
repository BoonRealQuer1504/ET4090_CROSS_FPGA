module cross_tree_fabric (
    input wire clk,
    input wire rst_n,
    input wire [1:0] request_owner,
    output wire [1:0] resource_owner,
    output reg locked,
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
    output wire [10:0] disclosure_published_count,
    output wire  mem_wr_valid,
    input wire  mem_wr_ready,
    output wire  mem_wr_bank,
    output wire [10:0] mem_wr_node,
    output wire [3:0] mem_wr_word,
    output wire [31:0] mem_wr_data,
    input wire  mem_wr_error,
    output wire  mem_rd_valid,
    input wire  mem_rd_ready,
    output wire  mem_rd_bank,
    output wire [10:0] mem_rd_node,
    output wire [3:0] mem_rd_word,
    input wire  mem_rsp_valid,
    output wire  mem_rsp_ready,
    input wire [31:0] mem_rsp_data,
    input wire  mem_rsp_error,
    output wire  shake_start,
    output wire  shake_mode,
    output wire [15:0] shake_msg_len,
    output wire [15:0] shake_out_len,
    output wire [15:0] shake_dsc,
    output wire [7:0] shake_in_data,
    output wire  shake_in_valid,
    input wire  shake_in_ready,
    input wire [7:0] shake_out_data,
    input wire  shake_out_valid,
    output wire  shake_out_ready,
    input wire  shake_busy,
    input wire  shake_done,
    input wire  shake_error
);

reg [1:0] owner_reg;
assign resource_owner = locked ? owner_reg : request_owner;

wire selected_done;
wire requested_start;
wire accept_start;

assign selected_done =
    (owner_reg == 2'd0) ? seed_done :
    (owner_reg == 2'd1) ? merkle_done :
    (owner_reg == 2'd2) ? disclosure_done : 1'b0;

assign requested_start =
    (request_owner == 2'd0) ? seed_start :
    (request_owner == 2'd1) ? merkle_start :
    (request_owner == 2'd2) ? disclosure_start : 1'b0;

assign accept_start = requested_start
    && (request_owner != 2'd3)
    && (!locked ||
        (selected_done && owner_reg == request_owner));

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        owner_reg <= 2'd0;
        locked <= 1'b0;
    end else begin
        if (locked && selected_done)
            locked <= 1'b0;

        if (accept_start) begin
            owner_reg <= request_owner;
            locked <= 1'b1;
        end
    end
end

wire  seed_mem_wr_valid;
wire  seed_mem_wr_bank;
wire [10:0] seed_mem_wr_node;
wire [3:0] seed_mem_wr_word;
wire [31:0] seed_mem_wr_data;
wire  seed_mem_rd_valid;
wire  seed_mem_rd_bank;
wire [10:0] seed_mem_rd_node;
wire [3:0] seed_mem_rd_word;
wire  seed_mem_rsp_ready;
wire  seed_shake_start;
wire  seed_shake_mode;
wire [15:0] seed_shake_msg_len;
wire [15:0] seed_shake_out_len;
wire [15:0] seed_shake_dsc;
wire [7:0] seed_shake_in_data;
wire  seed_shake_in_valid;
wire  seed_shake_out_ready;

cross_seed_tree_ctrl u_seed (
    .clk(clk),
    .rst_n(rst_n),
    .start(accept_start && (request_owner == 2'd0)),
    .profile(seed_profile),
    .in_data(seed_in_data),
    .in_valid(seed_in_valid),
    .in_ready(seed_in_ready),
    .out_data(seed_out_data),
    .out_leaf(seed_out_leaf),
    .out_word(seed_out_word),
    .out_valid(seed_out_valid),
    .out_ready(seed_out_ready),
    .busy(seed_busy),
    .done(seed_done),
    .error(seed_error),
    .mem_wr_valid(seed_mem_wr_valid),
    .mem_wr_ready((resource_owner == 2'd0) ? mem_wr_ready : 0),
    .mem_wr_bank(seed_mem_wr_bank),
    .mem_wr_node(seed_mem_wr_node),
    .mem_wr_word(seed_mem_wr_word),
    .mem_wr_data(seed_mem_wr_data),
    .mem_wr_error((resource_owner == 2'd0) ? mem_wr_error : 0),
    .mem_rd_valid(seed_mem_rd_valid),
    .mem_rd_ready((resource_owner == 2'd0) ? mem_rd_ready : 0),
    .mem_rd_bank(seed_mem_rd_bank),
    .mem_rd_node(seed_mem_rd_node),
    .mem_rd_word(seed_mem_rd_word),
    .mem_rsp_valid((resource_owner == 2'd0) ? mem_rsp_valid : 0),
    .mem_rsp_ready(seed_mem_rsp_ready),
    .mem_rsp_data((resource_owner == 2'd0) ? mem_rsp_data : 0),
    .mem_rsp_error((resource_owner == 2'd0) ? mem_rsp_error : 0),
    .shake_start(seed_shake_start),
    .shake_mode(seed_shake_mode),
    .shake_msg_len(seed_shake_msg_len),
    .shake_out_len(seed_shake_out_len),
    .shake_dsc(seed_shake_dsc),
    .shake_in_data(seed_shake_in_data),
    .shake_in_valid(seed_shake_in_valid),
    .shake_in_ready((resource_owner == 2'd0) ? shake_in_ready : 0),
    .shake_out_data((resource_owner == 2'd0) ? shake_out_data : 0),
    .shake_out_valid((resource_owner == 2'd0) ? shake_out_valid : 0),
    .shake_out_ready(seed_shake_out_ready),
    .shake_busy((resource_owner == 2'd0) ? shake_busy : 0),
    .shake_done((resource_owner == 2'd0) ? shake_done : 0),
    .shake_error((resource_owner == 2'd0) ? shake_error : 0)
);

wire  merkle_mem_wr_valid;
wire  merkle_mem_wr_bank;
wire [10:0] merkle_mem_wr_node;
wire [3:0] merkle_mem_wr_word;
wire [31:0] merkle_mem_wr_data;
wire  merkle_mem_rd_valid;
wire  merkle_mem_rd_bank;
wire [10:0] merkle_mem_rd_node;
wire [3:0] merkle_mem_rd_word;
wire  merkle_mem_rsp_ready;
wire  merkle_shake_start;
wire  merkle_shake_mode;
wire [15:0] merkle_shake_msg_len;
wire [15:0] merkle_shake_out_len;
wire [15:0] merkle_shake_dsc;
wire [7:0] merkle_shake_in_data;
wire  merkle_shake_in_valid;
wire  merkle_shake_out_ready;

cross_merkle_tree_ctrl u_merkle (
    .clk(clk),
    .rst_n(rst_n),
    .start(accept_start && (request_owner == 2'd1)),
    .profile(merkle_profile),
    .in_data(merkle_in_data),
    .in_valid(merkle_in_valid),
    .in_ready(merkle_in_ready),
    .out_data(merkle_out_data),
    .out_word(merkle_out_word),
    .out_valid(merkle_out_valid),
    .out_ready(merkle_out_ready),
    .busy(merkle_busy),
    .done(merkle_done),
    .error(merkle_error),
    .mem_wr_valid(merkle_mem_wr_valid),
    .mem_wr_ready((resource_owner == 2'd1) ? mem_wr_ready : 0),
    .mem_wr_bank(merkle_mem_wr_bank),
    .mem_wr_node(merkle_mem_wr_node),
    .mem_wr_word(merkle_mem_wr_word),
    .mem_wr_data(merkle_mem_wr_data),
    .mem_wr_error((resource_owner == 2'd1) ? mem_wr_error : 0),
    .mem_rd_valid(merkle_mem_rd_valid),
    .mem_rd_ready((resource_owner == 2'd1) ? mem_rd_ready : 0),
    .mem_rd_bank(merkle_mem_rd_bank),
    .mem_rd_node(merkle_mem_rd_node),
    .mem_rd_word(merkle_mem_rd_word),
    .mem_rsp_valid((resource_owner == 2'd1) ? mem_rsp_valid : 0),
    .mem_rsp_ready(merkle_mem_rsp_ready),
    .mem_rsp_data((resource_owner == 2'd1) ? mem_rsp_data : 0),
    .mem_rsp_error((resource_owner == 2'd1) ? mem_rsp_error : 0),
    .shake_start(merkle_shake_start),
    .shake_mode(merkle_shake_mode),
    .shake_msg_len(merkle_shake_msg_len),
    .shake_out_len(merkle_shake_out_len),
    .shake_dsc(merkle_shake_dsc),
    .shake_in_data(merkle_shake_in_data),
    .shake_in_valid(merkle_shake_in_valid),
    .shake_in_ready((resource_owner == 2'd1) ? shake_in_ready : 0),
    .shake_out_data((resource_owner == 2'd1) ? shake_out_data : 0),
    .shake_out_valid((resource_owner == 2'd1) ? shake_out_valid : 0),
    .shake_out_ready(merkle_shake_out_ready),
    .shake_busy((resource_owner == 2'd1) ? shake_busy : 0),
    .shake_done((resource_owner == 2'd1) ? shake_done : 0),
    .shake_error((resource_owner == 2'd1) ? shake_error : 0)
);

wire  disclosure_mem_wr_valid;
wire  disclosure_mem_wr_bank;
wire [10:0] disclosure_mem_wr_node;
wire [3:0] disclosure_mem_wr_word;
wire [31:0] disclosure_mem_wr_data;
wire  disclosure_mem_rd_valid;
wire  disclosure_mem_rd_bank;
wire [10:0] disclosure_mem_rd_node;
wire [3:0] disclosure_mem_rd_word;
wire  disclosure_mem_rsp_ready;
wire  disclosure_shake_start;
wire  disclosure_shake_mode;
wire [15:0] disclosure_shake_msg_len;
wire [15:0] disclosure_shake_out_len;
wire [15:0] disclosure_shake_dsc;
wire [7:0] disclosure_shake_in_data;
wire  disclosure_shake_in_valid;
wire  disclosure_shake_out_ready;

cross_tree_disclosure_ctrl u_disclosure (
    .clk(clk),
    .rst_n(rst_n),
    .start(accept_start && (request_owner == 2'd2)),
    .op(disclosure_op),
    .profile(disclosure_profile),
    .salt(disclosure_salt),
    .payload_words(disclosure_payload_words),
    .challenge_bit(disclosure_challenge_bit),
    .challenge_valid(disclosure_challenge_valid),
    .challenge_ready(disclosure_challenge_ready),
    .in_data(disclosure_in_data),
    .in_valid(disclosure_in_valid),
    .in_ready(disclosure_in_ready),
    .out_data(disclosure_out_data),
    .out_valid(disclosure_out_valid),
    .out_ready(disclosure_out_ready),
    .out_node(disclosure_out_node),
    .out_word(disclosure_out_word),
    .busy(disclosure_busy),
    .done(disclosure_done),
    .error(disclosure_error),
    .published_count(disclosure_published_count),
    .mem_wr_valid(disclosure_mem_wr_valid),
    .mem_wr_ready((resource_owner == 2'd2) ? mem_wr_ready : 0),
    .mem_wr_bank(disclosure_mem_wr_bank),
    .mem_wr_node(disclosure_mem_wr_node),
    .mem_wr_word(disclosure_mem_wr_word),
    .mem_wr_data(disclosure_mem_wr_data),
    .mem_wr_error((resource_owner == 2'd2) ? mem_wr_error : 0),
    .mem_rd_valid(disclosure_mem_rd_valid),
    .mem_rd_ready((resource_owner == 2'd2) ? mem_rd_ready : 0),
    .mem_rd_bank(disclosure_mem_rd_bank),
    .mem_rd_node(disclosure_mem_rd_node),
    .mem_rd_word(disclosure_mem_rd_word),
    .mem_rsp_valid((resource_owner == 2'd2) ? mem_rsp_valid : 0),
    .mem_rsp_ready(disclosure_mem_rsp_ready),
    .mem_rsp_data((resource_owner == 2'd2) ? mem_rsp_data : 0),
    .mem_rsp_error((resource_owner == 2'd2) ? mem_rsp_error : 0),
    .shake_start(disclosure_shake_start),
    .shake_mode(disclosure_shake_mode),
    .shake_msg_len(disclosure_shake_msg_len),
    .shake_out_len(disclosure_shake_out_len),
    .shake_dsc(disclosure_shake_dsc),
    .shake_in_data(disclosure_shake_in_data),
    .shake_in_valid(disclosure_shake_in_valid),
    .shake_in_ready((resource_owner == 2'd2) ? shake_in_ready : 0),
    .shake_out_data((resource_owner == 2'd2) ? shake_out_data : 0),
    .shake_out_valid((resource_owner == 2'd2) ? shake_out_valid : 0),
    .shake_out_ready(disclosure_shake_out_ready),
    .shake_busy((resource_owner == 2'd2) ? shake_busy : 0),
    .shake_done((resource_owner == 2'd2) ? shake_done : 0),
    .shake_error((resource_owner == 2'd2) ? shake_error : 0)
);

assign mem_wr_valid = (resource_owner == 2'd0) ? seed_mem_wr_valid : (resource_owner == 2'd1) ? merkle_mem_wr_valid : (resource_owner == 2'd2) ? disclosure_mem_wr_valid : 0;
assign mem_wr_bank = (resource_owner == 2'd0) ? seed_mem_wr_bank : (resource_owner == 2'd1) ? merkle_mem_wr_bank : (resource_owner == 2'd2) ? disclosure_mem_wr_bank : 0;
assign mem_wr_node = (resource_owner == 2'd0) ? seed_mem_wr_node : (resource_owner == 2'd1) ? merkle_mem_wr_node : (resource_owner == 2'd2) ? disclosure_mem_wr_node : 0;
assign mem_wr_word = (resource_owner == 2'd0) ? seed_mem_wr_word : (resource_owner == 2'd1) ? merkle_mem_wr_word : (resource_owner == 2'd2) ? disclosure_mem_wr_word : 0;
assign mem_wr_data = (resource_owner == 2'd0) ? seed_mem_wr_data : (resource_owner == 2'd1) ? merkle_mem_wr_data : (resource_owner == 2'd2) ? disclosure_mem_wr_data : 0;
assign mem_rd_valid = (resource_owner == 2'd0) ? seed_mem_rd_valid : (resource_owner == 2'd1) ? merkle_mem_rd_valid : (resource_owner == 2'd2) ? disclosure_mem_rd_valid : 0;
assign mem_rd_bank = (resource_owner == 2'd0) ? seed_mem_rd_bank : (resource_owner == 2'd1) ? merkle_mem_rd_bank : (resource_owner == 2'd2) ? disclosure_mem_rd_bank : 0;
assign mem_rd_node = (resource_owner == 2'd0) ? seed_mem_rd_node : (resource_owner == 2'd1) ? merkle_mem_rd_node : (resource_owner == 2'd2) ? disclosure_mem_rd_node : 0;
assign mem_rd_word = (resource_owner == 2'd0) ? seed_mem_rd_word : (resource_owner == 2'd1) ? merkle_mem_rd_word : (resource_owner == 2'd2) ? disclosure_mem_rd_word : 0;
assign mem_rsp_ready = (resource_owner == 2'd0) ? seed_mem_rsp_ready : (resource_owner == 2'd1) ? merkle_mem_rsp_ready : (resource_owner == 2'd2) ? disclosure_mem_rsp_ready : 0;
assign shake_start = (resource_owner == 2'd0) ? seed_shake_start : (resource_owner == 2'd1) ? merkle_shake_start : (resource_owner == 2'd2) ? disclosure_shake_start : 0;
assign shake_mode = (resource_owner == 2'd0) ? seed_shake_mode : (resource_owner == 2'd1) ? merkle_shake_mode : (resource_owner == 2'd2) ? disclosure_shake_mode : 0;
assign shake_msg_len = (resource_owner == 2'd0) ? seed_shake_msg_len : (resource_owner == 2'd1) ? merkle_shake_msg_len : (resource_owner == 2'd2) ? disclosure_shake_msg_len : 0;
assign shake_out_len = (resource_owner == 2'd0) ? seed_shake_out_len : (resource_owner == 2'd1) ? merkle_shake_out_len : (resource_owner == 2'd2) ? disclosure_shake_out_len : 0;
assign shake_dsc = (resource_owner == 2'd0) ? seed_shake_dsc : (resource_owner == 2'd1) ? merkle_shake_dsc : (resource_owner == 2'd2) ? disclosure_shake_dsc : 0;
assign shake_in_data = (resource_owner == 2'd0) ? seed_shake_in_data : (resource_owner == 2'd1) ? merkle_shake_in_data : (resource_owner == 2'd2) ? disclosure_shake_in_data : 0;
assign shake_in_valid = (resource_owner == 2'd0) ? seed_shake_in_valid : (resource_owner == 2'd1) ? merkle_shake_in_valid : (resource_owner == 2'd2) ? disclosure_shake_in_valid : 0;
assign shake_out_ready = (resource_owner == 2'd0) ? seed_shake_out_ready : (resource_owner == 2'd1) ? merkle_shake_out_ready : (resource_owner == 2'd2) ? disclosure_shake_out_ready : 0;

endmodule
