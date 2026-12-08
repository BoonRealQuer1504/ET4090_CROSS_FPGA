module cross_verify_digest(

    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire checks_ok,

    input wire [15:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output wire [1:0] out_kind,
    output wire [7:0] out_index,out_data,
    output wire out_valid,
    input wire out_ready,

    output wire busy,done,error,verified,
    output wire match_cmt,match_chall2
);

wire xof_start,xof_mode_shake256,xof_abort;

wire [17:0] xof_msg_len;

wire [15:0] xof_out_len,xof_dsc;

wire [7:0] xof_in_data,xof_out_data;

wire xof_in_valid,xof_in_ready;

wire xof_out_valid,xof_out_ready;

wire xof_busy,xof_done,xof_error;


// Digest control client.

cross_verify_digest_client client(

    .clk(clk),
    .rst_n(rst_n),
    .start(start),
    .profile(profile),
    .checks_ok(checks_ok),

    .in_data(in_data),
    .in_valid(in_valid),
    .in_ready(in_ready),

    .out_kind(out_kind),
    .out_index(out_index),
    .out_data(out_data),

    .out_valid(out_valid),
    .out_ready(out_ready),

    .busy(busy),
    .done(done),
    .error(error),
    .verified(verified),

    .match_cmt(match_cmt),
    .match_chall2(match_chall2),

    .xof_start(xof_start),
    .xof_mode_shake256(xof_mode_shake256),
    .xof_msg_len(xof_msg_len),
    .xof_out_len(xof_out_len),
    .xof_dsc(xof_dsc),

    .xof_in_data(xof_in_data),
    .xof_in_valid(xof_in_valid),
    .xof_in_ready(xof_in_ready),

    .xof_out_data(xof_out_data),
    .xof_out_valid(xof_out_valid),
    .xof_out_ready(xof_out_ready),

    .xof_busy(xof_busy),
    .xof_done(xof_done),
    .xof_error(xof_error),
    .xof_abort(xof_abort)
);


// One SHAKE engine reused for three hashes.

cross_shake_dsc #(
    .MSG_W(18)
) xof(

    .clk(clk),
    .rst_n(rst_n && !xof_abort),
    .start(xof_start),

    .mode_shake256(xof_mode_shake256),
    .msg_len(xof_msg_len),
    .out_len(xof_out_len),
    .dsc(xof_dsc),

    .in_data(xof_in_data),
    .in_valid(xof_in_valid),
    .in_ready(xof_in_ready),

    .out_data(xof_out_data),
    .out_valid(xof_out_valid),
    .out_ready(xof_out_ready),

    .busy(xof_busy),
    .done(xof_done),
    .error(xof_error)
);

endmodule
