// Generated P5.1 system; one SHAKE core, one retained tree memory.

module cross_p56_core (
    input wire  clk,
    input wire  rst_n,
    input wire [1:0] request_owner,
    output wire [1:0] resource_owner,
    output wire  locked,
    output wire [3:0] accepted_start,
    output wire [3:0] rejected_start,
    input wire  sample_start,
    input wire  sample_mode_shake256,
    input wire [15:0] sample_msg_len,
    input wire [15:0] sample_dsc,
    input wire [1:0] sample_field0,
    input wire  sample_nonzero0,
    input wire [15:0] sample_count0,
    input wire [15:0] sample_budget0,
    input wire [1:0] sample_field1,
    input wire  sample_nonzero1,
    input wire [15:0] sample_count1,
    input wire [15:0] sample_budget1,
    input wire [15:0] sample_tail_len,
    input wire [7:0] sample_in_data,
    input wire  sample_in_valid,
    output wire  sample_in_ready,
    output wire [8:0] sample_data,
    output wire  sample_valid,
    input wire  sample_ready,
    output wire  sample_segment,
    output wire [7:0] sample_tail_data,
    output wire  sample_tail_valid,
    input wire  sample_tail_ready,
    output wire  sample_busy,
    output wire  sample_done,
    output wire  sample_error,
    input wire  challenge_start,
    input wire  challenge_mode_shake256,
    input wire [15:0] challenge_msg_len,
    input wire [9:0] challenge_length_t,
    input wire [9:0] challenge_weight_w,
    input wire [15:0] challenge_byte_budget,
    input wire [7:0] challenge_in_data,
    input wire  challenge_in_valid,
    output wire  challenge_in_ready,
    output wire  challenge_out_bit,
    output wire [9:0] challenge_out_index,
    output wire  challenge_out_valid,
    input wire  challenge_out_ready,
    output wire  challenge_busy,
    output wire  challenge_done,
    output wire  challenge_error,
    input wire [1:0] tree_request_owner,
    output wire [1:0] tree_resource_owner,
    output wire  tree_locked,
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
    input wire  raw_start,
    input wire  raw_mode_shake256,
    input wire [15:0] raw_msg_len,
    input wire [15:0] raw_out_len,
    input wire [15:0] raw_dsc,
    input wire [7:0] raw_in_data,
    input wire  raw_in_valid,
    output wire  raw_in_ready,
    output wire [7:0] raw_out_data,
    output wire  raw_out_valid,
    input wire  raw_out_ready,
    output wire  raw_busy,
    output wire  raw_done,
    output wire  raw_error,
    input wire [1:0] arith_field_sel,
    input wire [1:0] arith_opcode,
    input wire [8:0] arith_a,
    input wire [8:0] arith_b,
    output wire [8:0] arith_result,
    output wire  arith_valid
,
output wire  m_rst_n,
output wire  m_wr_valid,
input wire  m_wr_ready,
output wire  m_wr_bank,
output wire [10:0] m_wr_node,
output wire [3:0] m_wr_word,
output wire [31:0] m_wr_data,
input wire  m_wr_error,
output wire  m_rd_valid,
input wire  m_rd_ready,
output wire  m_rd_bank,
output wire [10:0] m_rd_node,
output wire [3:0] m_rd_word,
input wire  m_rsp_valid,
output wire  m_rsp_ready,
input wire [31:0] m_rsp_data,
input wire  m_rsp_error
,
output wire  x_rst_n,
output wire  x_start,
output wire  x_mode_shake256,
output wire [17:0] x_msg_len,
output wire [15:0] x_out_len,
output wire [15:0] x_dsc,
output wire [7:0] x_in_data,
output wire  x_in_valid,
input wire  x_in_ready,
input wire [7:0] x_out_data,
input wire  x_out_valid,
output wire  x_out_ready,
input wire  x_busy,
input wire  x_done,
input wire  x_error
);


reg [1:0] owner_reg;
reg locked_reg;
reg abort_shake;

wire selected_done;
wire xof_busy;

wire tree_requested =
       (tree_request_owner == 2'd0 && seed_start)
    || (tree_request_owner == 2'd1 && merkle_start)
    || (tree_request_owner == 2'd2 && disclosure_start);

wire [3:0] request_bits = {
    raw_start,
    (seed_start || merkle_start || disclosure_start),
    challenge_start,
    sample_start
};

wire requested = (request_owner == 2'd2)
               ? tree_requested
               : request_bits[request_owner];

wire accept = rst_n && !locked_reg && !xof_busy && requested;

assign accepted_start = accept
                      ? (4'b0001 << request_owner)
                      : 4'b0000;

assign rejected_start = rst_n
                      ? request_bits & ~accepted_start
                      : 4'b0000;

assign resource_owner = locked_reg
                      ? owner_reg
                      : request_owner;

assign locked = locked_reg;

wire tree_accept = accepted_start[2];
wire route = rst_n && (locked_reg || accept) && !abort_shake;

assign selected_done =
    (owner_reg == 2'd0) ? sample_done :
    (owner_reg == 2'd1) ? challenge_done :
    (owner_reg == 2'd2) ?
        (seed_done || merkle_done || disclosure_done) :
    raw_done;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        owner_reg <= 2'd0;
        locked_reg <= 1'b0;
        abort_shake <= 1'b0;
    end else if (abort_shake) begin
        abort_shake <= 1'b0;
        locked_reg <= 1'b0;
    end else if (locked_reg && selected_done) begin
        if (xof_busy)
            abort_shake <= 1'b1;
        else
            locked_reg <= 1'b0;
    end else if (accept) begin
        owner_reg <= request_owner;
        locked_reg <= 1'b1;
    end
end

wire  xof_start;
wire  sample_xof_start;
wire  challenge_xof_start;
wire  tree_xof_start;
wire  xof_mode_shake256;
wire  sample_xof_mode_shake256;
wire  challenge_xof_mode_shake256;
wire  tree_xof_mode_shake256;
wire [15:0] xof_msg_len;
wire [15:0] sample_xof_msg_len;
wire [15:0] challenge_xof_msg_len;
wire [15:0] tree_xof_msg_len;
wire [15:0] xof_out_len;
wire [15:0] sample_xof_out_len;
wire [15:0] challenge_xof_out_len;
wire [15:0] tree_xof_out_len;
wire [15:0] xof_dsc;
wire [15:0] sample_xof_dsc;
wire [15:0] challenge_xof_dsc;
wire [15:0] tree_xof_dsc;
wire [7:0] xof_in_data;
wire [7:0] sample_xof_in_data;
wire [7:0] challenge_xof_in_data;
wire [7:0] tree_xof_in_data;
wire  xof_in_valid;
wire  sample_xof_in_valid;
wire  challenge_xof_in_valid;
wire  tree_xof_in_valid;
wire  xof_out_ready;
wire  sample_xof_out_ready;
wire  challenge_xof_out_ready;
wire  tree_xof_out_ready;
wire  xof_in_ready;
wire  sample_xof_in_ready;
wire  challenge_xof_in_ready;
wire  tree_xof_in_ready;
wire [7:0] xof_out_data;
wire [7:0] sample_xof_out_data;
wire [7:0] challenge_xof_out_data;
wire [7:0] tree_xof_out_data;
wire  xof_out_valid;
wire  sample_xof_out_valid;
wire  challenge_xof_out_valid;
wire  tree_xof_out_valid;
wire  sample_xof_busy;
wire  challenge_xof_busy;
wire  tree_xof_busy;
wire  xof_done;
wire  sample_xof_done;
wire  challenge_xof_done;
wire  tree_xof_done;
wire  xof_error;
wire  sample_xof_error;
wire  challenge_xof_error;
wire  tree_xof_error;
assign xof_start = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_start : (resource_owner == 2'd1) ? challenge_xof_start : (resource_owner == 2'd2) ? tree_xof_start : accepted_start[3];
assign xof_mode_shake256 = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_mode_shake256 : (resource_owner == 2'd1) ? challenge_xof_mode_shake256 : (resource_owner == 2'd2) ? tree_xof_mode_shake256 : raw_mode_shake256;
assign xof_msg_len = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_msg_len : (resource_owner == 2'd1) ? challenge_xof_msg_len : (resource_owner == 2'd2) ? tree_xof_msg_len : raw_msg_len;
assign xof_out_len = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_out_len : (resource_owner == 2'd1) ? challenge_xof_out_len : (resource_owner == 2'd2) ? tree_xof_out_len : raw_out_len;
assign xof_dsc = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_dsc : (resource_owner == 2'd1) ? challenge_xof_dsc : (resource_owner == 2'd2) ? tree_xof_dsc : raw_dsc;
assign xof_in_data = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_in_data : (resource_owner == 2'd1) ? challenge_xof_in_data : (resource_owner == 2'd2) ? tree_xof_in_data : raw_in_data;
assign xof_in_valid = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_in_valid : (resource_owner == 2'd1) ? challenge_xof_in_valid : (resource_owner == 2'd2) ? tree_xof_in_valid : raw_in_valid;
assign xof_out_ready = !route ? 0 : (resource_owner == 2'd0) ? sample_xof_out_ready : (resource_owner == 2'd1) ? challenge_xof_out_ready : (resource_owner == 2'd2) ? tree_xof_out_ready : raw_out_ready;
assign sample_xof_in_ready = (route && resource_owner == 2'd0) ? xof_in_ready : 0;
assign challenge_xof_in_ready = (route && resource_owner == 2'd1) ? xof_in_ready : 0;
assign tree_xof_in_ready = (route && resource_owner == 2'd2) ? xof_in_ready : 0;
assign raw_in_ready = (route && resource_owner == 2'd3) ? xof_in_ready : 0;
assign sample_xof_out_data = (route && resource_owner == 2'd0) ? xof_out_data : 0;
assign challenge_xof_out_data = (route && resource_owner == 2'd1) ? xof_out_data : 0;
assign tree_xof_out_data = (route && resource_owner == 2'd2) ? xof_out_data : 0;
assign raw_out_data = (route && resource_owner == 2'd3) ? xof_out_data : 0;
assign sample_xof_out_valid = (route && resource_owner == 2'd0) ? xof_out_valid : 0;
assign challenge_xof_out_valid = (route && resource_owner == 2'd1) ? xof_out_valid : 0;
assign tree_xof_out_valid = (route && resource_owner == 2'd2) ? xof_out_valid : 0;
assign raw_out_valid = (route && resource_owner == 2'd3) ? xof_out_valid : 0;
assign sample_xof_busy = (route && resource_owner == 2'd0) ? xof_busy : 0;
assign challenge_xof_busy = (route && resource_owner == 2'd1) ? xof_busy : 0;
assign tree_xof_busy = (route && resource_owner == 2'd2) ? xof_busy : 0;
assign raw_busy = (route && resource_owner == 2'd3) ? xof_busy : 0;
assign sample_xof_done = (route && resource_owner == 2'd0) ? xof_done : 0;
assign challenge_xof_done = (route && resource_owner == 2'd1) ? xof_done : 0;
assign tree_xof_done = (route && resource_owner == 2'd2) ? xof_done : 0;
assign raw_done = (route && resource_owner == 2'd3) ? xof_done : 0;
assign sample_xof_error = (route && resource_owner == 2'd0) ? xof_error : 0;
assign challenge_xof_error = (route && resource_owner == 2'd1) ? xof_error : 0;
assign tree_xof_error = (route && resource_owner == 2'd2) ? xof_error : 0;
assign raw_error = (route && resource_owner == 2'd3) ? xof_error : 0;
cross_sample_unit_v22_client u_sample (
    .clk(clk),
    .rst_n(rst_n),
    .start(accepted_start[0]),
    .mode_shake256(sample_mode_shake256),
    .msg_len(sample_msg_len),
    .dsc(sample_dsc),
    .field0(sample_field0),
    .nonzero0(sample_nonzero0),
    .count0(sample_count0),
    .budget0(sample_budget0),
    .field1(sample_field1),
    .nonzero1(sample_nonzero1),
    .count1(sample_count1),
    .budget1(sample_budget1),
    .tail_len(sample_tail_len),
    .in_data(sample_in_data),
    .in_valid(sample_in_valid),
    .in_ready(sample_in_ready),
    .sample_data(sample_data),
    .sample_valid(sample_valid),
    .sample_ready(sample_ready),
    .sample_segment(sample_segment),
    .tail_data(sample_tail_data),
    .tail_valid(sample_tail_valid),
    .tail_ready(sample_tail_ready),
    .busy(sample_busy),
    .done(sample_done),
    .error(sample_error),
    .xof_start(sample_xof_start),
    .xof_mode_shake256(sample_xof_mode_shake256),
    .xof_msg_len(sample_xof_msg_len),
    .xof_out_len(sample_xof_out_len),
    .xof_dsc(sample_xof_dsc),
    .xof_in_data(sample_xof_in_data),
    .xof_in_valid(sample_xof_in_valid),
    .xof_in_ready(sample_xof_in_ready),
    .xof_out_data(sample_xof_out_data),
    .xof_out_valid(sample_xof_out_valid),
    .xof_out_ready(sample_xof_out_ready),
    .xof_busy(sample_xof_busy),
    .xof_done(sample_xof_done),
    .xof_error(sample_xof_error)
);

cross_challenge2_unit_client u_challenge (
    .clk(clk),
    .rst_n(rst_n),
    .start(accepted_start[1]),
    .mode_shake256(challenge_mode_shake256),
    .msg_len(challenge_msg_len),
    .length_t(challenge_length_t),
    .weight_w(challenge_weight_w),
    .byte_budget(challenge_byte_budget),
    .in_data(challenge_in_data),
    .in_valid(challenge_in_valid),
    .in_ready(challenge_in_ready),
    .out_bit(challenge_out_bit),
    .out_index(challenge_out_index),
    .out_valid(challenge_out_valid),
    .out_ready(challenge_out_ready),
    .busy(challenge_busy),
    .done(challenge_done),
    .error(challenge_error),
    .xof_start(challenge_xof_start),
    .xof_mode_shake256(challenge_xof_mode_shake256),
    .xof_msg_len(challenge_xof_msg_len),
    .xof_out_len(challenge_xof_out_len),
    .xof_dsc(challenge_xof_dsc),
    .xof_in_data(challenge_xof_in_data),
    .xof_in_valid(challenge_xof_in_valid),
    .xof_in_ready(challenge_xof_in_ready),
    .xof_out_data(challenge_xof_out_data),
    .xof_out_valid(challenge_xof_out_valid),
    .xof_out_ready(challenge_xof_out_ready),
    .xof_busy(challenge_xof_busy),
    .xof_done(challenge_xof_done),
    .xof_error(challenge_xof_error)
);

cross_p56_tree u_tree(
 .clk(clk),
 .rst_n(rst_n),
 .request_owner(tree_request_owner),
 .resource_owner(tree_resource_owner),
 .locked(tree_locked),
 .seed_start(tree_accept && (tree_request_owner == 2'd0) && seed_start),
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
 .merkle_start(tree_accept && (tree_request_owner == 2'd1) && merkle_start),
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
 .disclosure_start(tree_accept && (tree_request_owner == 2'd2) && disclosure_start),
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
 .xof_start(tree_xof_start),
 .xof_mode_shake256(tree_xof_mode_shake256),
 .xof_msg_len(tree_xof_msg_len),
 .xof_out_len(tree_xof_out_len),
 .xof_dsc(tree_xof_dsc),
 .xof_in_data(tree_xof_in_data),
 .xof_in_valid(tree_xof_in_valid),
 .xof_in_ready(tree_xof_in_ready),
 .xof_out_data(tree_xof_out_data),
 .xof_out_valid(tree_xof_out_valid),
 .xof_out_ready(tree_xof_out_ready),
 .xof_busy(tree_xof_busy),
 .xof_done(tree_xof_done),
 .xof_error(tree_xof_error),
 .m_rst_n(m_rst_n),
 .m_wr_valid(m_wr_valid),
 .m_wr_ready(m_wr_ready),
 .m_wr_bank(m_wr_bank),
 .m_wr_node(m_wr_node),
 .m_wr_word(m_wr_word),
 .m_wr_data(m_wr_data),
 .m_wr_error(m_wr_error),
 .m_rd_valid(m_rd_valid),
 .m_rd_ready(m_rd_ready),
 .m_rd_bank(m_rd_bank),
 .m_rd_node(m_rd_node),
 .m_rd_word(m_rd_word),
 .m_rsp_valid(m_rsp_valid),
 .m_rsp_ready(m_rsp_ready),
 .m_rsp_data(m_rsp_data),
 .m_rsp_error(m_rsp_error)
);






assign x_rst_n=rst_n && !abort_shake;
assign x_start=xof_start;
assign x_mode_shake256=xof_mode_shake256;
assign x_msg_len=xof_msg_len;
assign x_out_len=xof_out_len;
assign x_dsc=xof_dsc;
assign x_in_data=xof_in_data;
assign x_in_valid=xof_in_valid;
assign xof_in_ready=x_in_ready;
assign xof_out_data=x_out_data;
assign xof_out_valid=x_out_valid;
assign x_out_ready=xof_out_ready;
assign xof_busy=x_busy;
assign xof_done=x_done;
assign xof_error=x_error;
assign arith_result=9'd0; assign arith_valid=1'b0;
endmodule
