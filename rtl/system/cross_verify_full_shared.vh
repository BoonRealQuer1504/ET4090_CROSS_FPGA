wire shared_x_rst_n;
wire fr_x_rst_n;
wire sd_x_rst_n;
wire mk_x_rst_n;
wire op_x_rst_n;
wire hi_x_rst_n;
wire digest_abort;
assign shared_x_rst_n=(stage==DIGEST) ? (core_rst_n && !digest_abort) : (stage==FRONT) ? fr_x_rst_n : (stage==SEED) ? sd_x_rst_n : (stage==MERKLE) ? mk_x_rst_n : (stage==OCTX || stage==OPEN) ? op_x_rst_n : (stage==HCTX || stage==HIDDEN) ? hi_x_rst_n : core_rst_n;
wire shared_x_start;
wire fr_x_start;
wire sd_x_start;
wire mk_x_start;
wire op_x_start;
wire hi_x_start;
wire pk_x_start;
wire dg_x_start;
assign shared_x_start=(stage==FRONT) ? fr_x_start : (stage==SEED) ? sd_x_start : (stage==MERKLE) ? mk_x_start : (stage==OCTX || stage==OPEN) ? op_x_start : (stage==HCTX || stage==HIDDEN) ? hi_x_start : (stage==PKEXP) ? pk_x_start : (stage==DIGEST) ? dg_x_start : 1'd0;
wire shared_x_mode_shake256;
wire fr_x_mode_shake256;
wire sd_x_mode_shake256;
wire mk_x_mode_shake256;
wire op_x_mode_shake256;
wire hi_x_mode_shake256;
wire pk_x_mode_shake256;
wire dg_x_mode_shake256;
assign shared_x_mode_shake256=(stage==FRONT) ? fr_x_mode_shake256 : (stage==SEED) ? sd_x_mode_shake256 : (stage==MERKLE) ? mk_x_mode_shake256 : (stage==OCTX || stage==OPEN) ? op_x_mode_shake256 : (stage==HCTX || stage==HIDDEN) ? hi_x_mode_shake256 : (stage==PKEXP) ? pk_x_mode_shake256 : (stage==DIGEST) ? dg_x_mode_shake256 : 1'd0;
wire [17:0] shared_x_msg_len;
wire [17:0] fr_x_msg_len;
wire [17:0] sd_x_msg_len;
wire [17:0] mk_x_msg_len;
wire [17:0] op_x_msg_len;
wire [17:0] hi_x_msg_len;
wire [15:0] pk_x_msg_len;
wire [17:0] dg_x_msg_len;
assign shared_x_msg_len=(stage==FRONT) ? fr_x_msg_len : (stage==SEED) ? sd_x_msg_len : (stage==MERKLE) ? mk_x_msg_len : (stage==OCTX || stage==OPEN) ? op_x_msg_len : (stage==HCTX || stage==HIDDEN) ? hi_x_msg_len : (stage==PKEXP) ? pk_x_msg_len : (stage==DIGEST) ? dg_x_msg_len : 18'd0;
wire [15:0] shared_x_out_len;
wire [15:0] fr_x_out_len;
wire [15:0] sd_x_out_len;
wire [15:0] mk_x_out_len;
wire [15:0] op_x_out_len;
wire [15:0] hi_x_out_len;
wire [15:0] pk_x_out_len;
wire [15:0] dg_x_out_len;
assign shared_x_out_len=(stage==FRONT) ? fr_x_out_len : (stage==SEED) ? sd_x_out_len : (stage==MERKLE) ? mk_x_out_len : (stage==OCTX || stage==OPEN) ? op_x_out_len : (stage==HCTX || stage==HIDDEN) ? hi_x_out_len : (stage==PKEXP) ? pk_x_out_len : (stage==DIGEST) ? dg_x_out_len : 16'd0;
wire [15:0] shared_x_dsc;
wire [15:0] fr_x_dsc;
wire [15:0] sd_x_dsc;
wire [15:0] mk_x_dsc;
wire [15:0] op_x_dsc;
wire [15:0] hi_x_dsc;
wire [15:0] pk_x_dsc;
wire [15:0] dg_x_dsc;
assign shared_x_dsc=(stage==FRONT) ? fr_x_dsc : (stage==SEED) ? sd_x_dsc : (stage==MERKLE) ? mk_x_dsc : (stage==OCTX || stage==OPEN) ? op_x_dsc : (stage==HCTX || stage==HIDDEN) ? hi_x_dsc : (stage==PKEXP) ? pk_x_dsc : (stage==DIGEST) ? dg_x_dsc : 16'd0;
wire [7:0] shared_x_in_data;
wire [7:0] fr_x_in_data;
wire [7:0] sd_x_in_data;
wire [7:0] mk_x_in_data;
wire [7:0] op_x_in_data;
wire [7:0] hi_x_in_data;
wire [7:0] pk_x_in_data;
wire [7:0] dg_x_in_data;
assign shared_x_in_data=(stage==FRONT) ? fr_x_in_data : (stage==SEED) ? sd_x_in_data : (stage==MERKLE) ? mk_x_in_data : (stage==OCTX || stage==OPEN) ? op_x_in_data : (stage==HCTX || stage==HIDDEN) ? hi_x_in_data : (stage==PKEXP) ? pk_x_in_data : (stage==DIGEST) ? dg_x_in_data : 8'd0;
wire shared_x_in_valid;
wire fr_x_in_valid;
wire sd_x_in_valid;
wire mk_x_in_valid;
wire op_x_in_valid;
wire hi_x_in_valid;
wire pk_x_in_valid;
wire dg_x_in_valid;
assign shared_x_in_valid=(stage==FRONT) ? fr_x_in_valid : (stage==SEED) ? sd_x_in_valid : (stage==MERKLE) ? mk_x_in_valid : (stage==OCTX || stage==OPEN) ? op_x_in_valid : (stage==HCTX || stage==HIDDEN) ? hi_x_in_valid : (stage==PKEXP) ? pk_x_in_valid : (stage==DIGEST) ? dg_x_in_valid : 1'd0;
wire shared_x_out_ready;
wire fr_x_out_ready;
wire sd_x_out_ready;
wire mk_x_out_ready;
wire op_x_out_ready;
wire hi_x_out_ready;
wire pk_x_out_ready;
wire dg_x_out_ready;
assign shared_x_out_ready=(stage==FRONT) ? fr_x_out_ready : (stage==SEED) ? sd_x_out_ready : (stage==MERKLE) ? mk_x_out_ready : (stage==OCTX || stage==OPEN) ? op_x_out_ready : (stage==HCTX || stage==HIDDEN) ? hi_x_out_ready : (stage==PKEXP) ? pk_x_out_ready : (stage==DIGEST) ? dg_x_out_ready : 1'd0;
wire shared_x_in_ready;
wire [7:0] shared_x_out_data;
wire shared_x_out_valid;
wire shared_x_busy;
wire shared_x_done;
wire shared_x_error;
wire shared_m_rst_n;
wire sd_m_rst_n;
wire mk_m_rst_n;
assign shared_m_rst_n=(stage==SEED) ? sd_m_rst_n : (stage==MERKLE) ? mk_m_rst_n : core_rst_n;
wire shared_m_wr_valid;
wire sd_m_wr_valid;
wire mk_m_wr_valid;
assign shared_m_wr_valid=(stage==SEED) ? sd_m_wr_valid : (stage==MERKLE) ? mk_m_wr_valid : 1'd0;
wire shared_m_wr_bank;
wire sd_m_wr_bank;
wire mk_m_wr_bank;
assign shared_m_wr_bank=(stage==SEED) ? sd_m_wr_bank : (stage==MERKLE) ? mk_m_wr_bank : 1'd0;
wire [10:0] shared_m_wr_node;
wire [10:0] sd_m_wr_node;
wire [10:0] mk_m_wr_node;
assign shared_m_wr_node=(stage==SEED) ? sd_m_wr_node : (stage==MERKLE) ? mk_m_wr_node : 11'd0;
wire [3:0] shared_m_wr_word;
wire [3:0] sd_m_wr_word;
wire [3:0] mk_m_wr_word;
assign shared_m_wr_word=(stage==SEED) ? sd_m_wr_word : (stage==MERKLE) ? mk_m_wr_word : 4'd0;
wire [31:0] shared_m_wr_data;
wire [31:0] sd_m_wr_data;
wire [31:0] mk_m_wr_data;
assign shared_m_wr_data=(stage==SEED) ? sd_m_wr_data : (stage==MERKLE) ? mk_m_wr_data : 32'd0;
wire shared_m_rd_valid;
wire sd_m_rd_valid;
wire mk_m_rd_valid;
assign shared_m_rd_valid=(stage==SEED) ? sd_m_rd_valid : (stage==MERKLE) ? mk_m_rd_valid : 1'd0;
wire shared_m_rd_bank;
wire sd_m_rd_bank;
wire mk_m_rd_bank;
assign shared_m_rd_bank=(stage==SEED) ? sd_m_rd_bank : (stage==MERKLE) ? mk_m_rd_bank : 1'd0;
wire [10:0] shared_m_rd_node;
wire [10:0] sd_m_rd_node;
wire [10:0] mk_m_rd_node;
assign shared_m_rd_node=(stage==SEED) ? sd_m_rd_node : (stage==MERKLE) ? mk_m_rd_node : 11'd0;
wire [3:0] shared_m_rd_word;
wire [3:0] sd_m_rd_word;
wire [3:0] mk_m_rd_word;
assign shared_m_rd_word=(stage==SEED) ? sd_m_rd_word : (stage==MERKLE) ? mk_m_rd_word : 4'd0;
wire shared_m_rsp_ready;
wire sd_m_rsp_ready;
wire mk_m_rsp_ready;
assign shared_m_rsp_ready=(stage==SEED) ? sd_m_rsp_ready : (stage==MERKLE) ? mk_m_rsp_ready : 1'd0;
wire shared_m_wr_ready;
wire shared_m_wr_error;
wire shared_m_rd_ready;
wire shared_m_rsp_valid;
wire [31:0] shared_m_rsp_data;
wire shared_m_rsp_error;
wire shared_v_rst_n;
wire op_v_rst_n;
wire hi_v_rst_n;
assign shared_v_rst_n=(stage==OCTX || stage==OPEN) ? op_v_rst_n : (stage==HCTX || stage==HIDDEN) ? hi_v_rst_n : core_rst_n;
wire shared_v_start;
wire op_v_start;
wire hi_v_start;
assign shared_v_start=(stage==OCTX || stage==OPEN) ? op_v_start : (stage==HCTX || stage==HIDDEN) ? hi_v_start : 1'd0;
wire [2:0] shared_v_cmd;
wire [2:0] op_v_cmd;
wire [2:0] hi_v_cmd;
assign shared_v_cmd=(stage==OCTX || stage==OPEN) ? op_v_cmd : (stage==HCTX || stage==HIDDEN) ? hi_v_cmd : 3'd0;
wire [4:0] shared_v_profile;
wire [4:0] op_v_profile;
wire [4:0] hi_v_profile;
assign shared_v_profile=(stage==OCTX || stage==OPEN) ? op_v_profile : (stage==HCTX || stage==HIDDEN) ? hi_v_profile : 5'd0;
wire [1:0] shared_v_field_sel;
wire [1:0] op_v_field_sel;
wire [1:0] hi_v_field_sel;
assign shared_v_field_sel=(stage==OCTX || stage==OPEN) ? op_v_field_sel : (stage==HCTX || stage==HIDDEN) ? hi_v_field_sel : 2'd0;
wire [7:0] shared_v_length;
wire [7:0] op_v_length;
wire [7:0] hi_v_length;
assign shared_v_length=(stage==OCTX || stage==OPEN) ? op_v_length : (stage==HCTX || stage==HIDDEN) ? hi_v_length : 8'd0;
wire [8:0] shared_v_in_a;
wire [8:0] op_v_in_a;
wire [8:0] hi_v_in_a;
assign shared_v_in_a=(stage==OCTX || stage==OPEN) ? op_v_in_a : (stage==HCTX || stage==HIDDEN) ? hi_v_in_a : 9'd0;
wire [8:0] shared_v_in_b;
wire [8:0] op_v_in_b;
wire [8:0] hi_v_in_b;
assign shared_v_in_b=(stage==OCTX || stage==OPEN) ? op_v_in_b : (stage==HCTX || stage==HIDDEN) ? hi_v_in_b : 9'd0;
wire shared_v_in_valid;
wire op_v_in_valid;
wire hi_v_in_valid;
assign shared_v_in_valid=(stage==OCTX || stage==OPEN) ? op_v_in_valid : (stage==HCTX || stage==HIDDEN) ? hi_v_in_valid : 1'd0;
wire shared_v_out_ready;
wire op_v_out_ready;
wire hi_v_out_ready;
assign shared_v_out_ready=(stage==OCTX || stage==OPEN) ? op_v_out_ready : (stage==HCTX || stage==HIDDEN) ? hi_v_out_ready : 1'd0;
wire shared_v_in_ready;
wire [8:0] shared_v_out_data;
wire [7:0] shared_v_out_index;
wire shared_v_out_valid;
wire shared_v_busy;
wire shared_v_done;
wire shared_v_error;
wire shared_v_v_loaded;
wire shared_v_w_loaded;
cross_verify_frontend_full_client u_fr(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==FRONT),
 .profile(pid),
 .pk_len(pklen),
 .message_len(mlen),
 .signature_len(siglen),
 .in_data(in_data),
 .in_valid(run && stage==FRONT && in_valid),
 .in_last(in_last),
 .in_ready(front_ir),
 .field_data(fd),
 .field_kind(fk),
 .field_index(fi),
 .field_response(),
 .field_valid(fv),
 .field_last(),
 .field_ready(front_fr),
 .out_data(fod),
 .out_kind(fok),
 .out_index(foi),
 .out_valid(fo),
 .out_ready(front_or),
 .busy(),
 .done(front_done),
 .error(front_error),
 .bus_x_rst_n(fr_x_rst_n),
 .bus_x_start(fr_x_start),
 .bus_x_mode_shake256(fr_x_mode_shake256),
 .bus_x_msg_len(fr_x_msg_len),
 .bus_x_out_len(fr_x_out_len),
 .bus_x_dsc(fr_x_dsc),
 .bus_x_in_data(fr_x_in_data),
 .bus_x_in_valid(fr_x_in_valid),
 .bus_x_out_ready(fr_x_out_ready),
 .bus_x_in_ready(((stage==FRONT) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==FRONT) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==FRONT) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==FRONT) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==FRONT) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==FRONT) ? shared_x_error : 1'd0))
);

cross_verify_seed_rebuild_full_client u_sd(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==SEED),
 .profile(pid),
 .payload_words(path_len>>2),
 .in_data(feed_data),
 .in_valid(iv && stage==SEED),
 .in_ready(s_ir),
 .out_data(s_data),
 .out_node(),
 .out_word(),
 .out_valid(s_ov),
 .out_ready(s_or),
 .published_count(),
 .busy(),
 .done(s_done),
 .error(s_error),
 .bus_x_rst_n(sd_x_rst_n),
 .bus_x_start(sd_x_start),
 .bus_x_mode_shake256(sd_x_mode_shake256),
 .bus_x_msg_len(sd_x_msg_len),
 .bus_x_out_len(sd_x_out_len),
 .bus_x_dsc(sd_x_dsc),
 .bus_x_in_data(sd_x_in_data),
 .bus_x_in_valid(sd_x_in_valid),
 .bus_x_out_ready(sd_x_out_ready),
 .bus_x_in_ready(((stage==SEED) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==SEED) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==SEED) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==SEED) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==SEED) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==SEED) ? shared_x_error : 1'd0)),
 .bus_m_rst_n(sd_m_rst_n),
 .bus_m_wr_valid(sd_m_wr_valid),
 .bus_m_wr_bank(sd_m_wr_bank),
 .bus_m_wr_node(sd_m_wr_node),
 .bus_m_wr_word(sd_m_wr_word),
 .bus_m_wr_data(sd_m_wr_data),
 .bus_m_rd_valid(sd_m_rd_valid),
 .bus_m_rd_bank(sd_m_rd_bank),
 .bus_m_rd_node(sd_m_rd_node),
 .bus_m_rd_word(sd_m_rd_word),
 .bus_m_rsp_ready(sd_m_rsp_ready),
 .bus_m_wr_ready(((stage==SEED) ? shared_m_wr_ready : 1'd0)),
 .bus_m_wr_error(((stage==SEED) ? shared_m_wr_error : 1'd0)),
 .bus_m_rd_ready(((stage==SEED) ? shared_m_rd_ready : 1'd0)),
 .bus_m_rsp_valid(((stage==SEED) ? shared_m_rsp_valid : 1'd0)),
 .bus_m_rsp_data(((stage==SEED) ? shared_m_rsp_data : 32'd0)),
 .bus_m_rsp_error(((stage==SEED) ? shared_m_rsp_error : 1'd0))
);

cross_verify_merkle_full_client u_mk(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==MERKLE),
 .profile(pid),
 .payload_words(proof_len>>2),
 .in_data(feed_data),
 .in_valid(iv && stage==MERKLE),
 .in_ready(m_ir),
 .out_data(m_data),
 .out_node(),
 .out_word(),
 .out_valid(m_ov),
 .out_ready(m_or),
 .published_count(),
 .busy(),
 .done(m_done),
 .error(m_error),
 .bus_x_rst_n(mk_x_rst_n),
 .bus_x_start(mk_x_start),
 .bus_x_mode_shake256(mk_x_mode_shake256),
 .bus_x_msg_len(mk_x_msg_len),
 .bus_x_out_len(mk_x_out_len),
 .bus_x_dsc(mk_x_dsc),
 .bus_x_in_data(mk_x_in_data),
 .bus_x_in_valid(mk_x_in_valid),
 .bus_x_out_ready(mk_x_out_ready),
 .bus_x_in_ready(((stage==MERKLE) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==MERKLE) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==MERKLE) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==MERKLE) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==MERKLE) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==MERKLE) ? shared_x_error : 1'd0)),
 .bus_m_rst_n(mk_m_rst_n),
 .bus_m_wr_valid(mk_m_wr_valid),
 .bus_m_wr_bank(mk_m_wr_bank),
 .bus_m_wr_node(mk_m_wr_node),
 .bus_m_wr_word(mk_m_wr_word),
 .bus_m_wr_data(mk_m_wr_data),
 .bus_m_rd_valid(mk_m_rd_valid),
 .bus_m_rd_bank(mk_m_rd_bank),
 .bus_m_rd_node(mk_m_rd_node),
 .bus_m_rd_word(mk_m_rd_word),
 .bus_m_rsp_ready(mk_m_rsp_ready),
 .bus_m_wr_ready(((stage==MERKLE) ? shared_m_wr_ready : 1'd0)),
 .bus_m_wr_error(((stage==MERKLE) ? shared_m_wr_error : 1'd0)),
 .bus_m_rd_ready(((stage==MERKLE) ? shared_m_rd_ready : 1'd0)),
 .bus_m_rsp_valid(((stage==MERKLE) ? shared_m_rsp_valid : 1'd0)),
 .bus_m_rsp_data(((stage==MERKLE) ? shared_m_rsp_data : 32'd0)),
 .bus_m_rsp_error(((stage==MERKLE) ? shared_m_rsp_error : 1'd0))
);

cross_verify_round_open_full_client u_op(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && (stage==OCTX || stage==OPEN)),
 .profile(pid),
 .load_context(stage==OCTX),
 .round_index(rid),
 .alpha(alpha),
 .in_data(feed_data[8:0]),
 .in_valid(iv && (stage==OCTX || stage==OPEN)),
 .in_ready(o_ir),
 .out_kind(o_kind),
 .out_index(o_idx),
 .out_data(o_data),
 .out_valid(o_ov),
 .out_ready(o_or),
 .busy(),
 .done(o_done),
 .error(o_error),
 .context_valid(o_context),
 .bus_x_rst_n(op_x_rst_n),
 .bus_x_start(op_x_start),
 .bus_x_mode_shake256(op_x_mode_shake256),
 .bus_x_msg_len(op_x_msg_len),
 .bus_x_out_len(op_x_out_len),
 .bus_x_dsc(op_x_dsc),
 .bus_x_in_data(op_x_in_data),
 .bus_x_in_valid(op_x_in_valid),
 .bus_x_out_ready(op_x_out_ready),
 .bus_x_in_ready(((stage==OCTX || stage==OPEN) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==OCTX || stage==OPEN) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==OCTX || stage==OPEN) ? shared_x_out_valid : 1'd0)),
 .bus_x_busy(((stage==OCTX || stage==OPEN) ? shared_x_busy : 1'd0)),
 .bus_x_done(((stage==OCTX || stage==OPEN) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==OCTX || stage==OPEN) ? shared_x_error : 1'd0)),
 .bus_v_rst_n(op_v_rst_n),
 .bus_v_start(op_v_start),
 .bus_v_cmd(op_v_cmd),
 .bus_v_profile(op_v_profile),
 .bus_v_field_sel(op_v_field_sel),
 .bus_v_length(op_v_length),
 .bus_v_in_a(op_v_in_a),
 .bus_v_in_b(op_v_in_b),
 .bus_v_in_valid(op_v_in_valid),
 .bus_v_out_ready(op_v_out_ready),
 .bus_v_in_ready(((stage==OCTX || stage==OPEN) ? shared_v_in_ready : 1'd0)),
 .bus_v_out_data(((stage==OCTX || stage==OPEN) ? shared_v_out_data : 9'd0)),
 .bus_v_out_index(((stage==OCTX || stage==OPEN) ? shared_v_out_index : 8'd0)),
 .bus_v_out_valid(((stage==OCTX || stage==OPEN) ? shared_v_out_valid : 1'd0)),
 .bus_v_done(((stage==OCTX || stage==OPEN) ? shared_v_done : 1'd0)),
 .bus_v_error(((stage==OCTX || stage==OPEN) ? shared_v_error : 1'd0)),
 .bus_v_w_loaded(((stage==OCTX || stage==OPEN) ? shared_v_w_loaded : 1'd0))
);

cross_verify_round_hidden_full_client u_hi(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && (stage==HCTX || stage==HIDDEN)),
 .profile(pid),
 .load_context(stage==HCTX),
 .round_index(rid),
 .alpha(alpha),
 .in_data(feed_data[8:0]),
 .in_valid(iv && (stage==HCTX || stage==HIDDEN)),
 .in_ready(h_ir),
 .out_kind(h_kind),
 .out_index(h_idx),
 .out_data(h_data),
 .out_valid(h_ov),
 .out_ready(h_or),
 .busy(),
 .done(h_done),
 .error(h_error),
 .context_valid(h_context),
 .bus_x_rst_n(hi_x_rst_n),
 .bus_x_start(hi_x_start),
 .bus_x_mode_shake256(hi_x_mode_shake256),
 .bus_x_msg_len(hi_x_msg_len),
 .bus_x_out_len(hi_x_out_len),
 .bus_x_dsc(hi_x_dsc),
 .bus_x_in_data(hi_x_in_data),
 .bus_x_in_valid(hi_x_in_valid),
 .bus_x_out_ready(hi_x_out_ready),
 .bus_x_in_ready(((stage==HCTX || stage==HIDDEN) ? shared_x_in_ready : 1'd0)),
 .bus_x_out_data(((stage==HCTX || stage==HIDDEN) ? shared_x_out_data : 8'd0)),
 .bus_x_out_valid(((stage==HCTX || stage==HIDDEN) ? shared_x_out_valid : 1'd0)),
 .bus_x_done(((stage==HCTX || stage==HIDDEN) ? shared_x_done : 1'd0)),
 .bus_x_error(((stage==HCTX || stage==HIDDEN) ? shared_x_error : 1'd0)),
 .bus_v_rst_n(hi_v_rst_n),
 .bus_v_start(hi_v_start),
 .bus_v_cmd(hi_v_cmd),
 .bus_v_profile(hi_v_profile),
 .bus_v_field_sel(hi_v_field_sel),
 .bus_v_length(hi_v_length),
 .bus_v_in_a(hi_v_in_a),
 .bus_v_in_b(hi_v_in_b),
 .bus_v_in_valid(hi_v_in_valid),
 .bus_v_out_ready(hi_v_out_ready),
 .bus_v_in_ready(((stage==HCTX || stage==HIDDEN) ? shared_v_in_ready : 1'd0)),
 .bus_v_out_data(((stage==HCTX || stage==HIDDEN) ? shared_v_out_data : 9'd0)),
 .bus_v_out_index(((stage==HCTX || stage==HIDDEN) ? shared_v_out_index : 8'd0)),
 .bus_v_out_valid(((stage==HCTX || stage==HIDDEN) ? shared_v_out_valid : 1'd0)),
 .bus_v_done(((stage==HCTX || stage==HIDDEN) ? shared_v_done : 1'd0)),
 .bus_v_error(((stage==HCTX || stage==HIDDEN) ? shared_v_error : 1'd0)),
 .bus_v_v_loaded(((stage==HCTX || stage==HIDDEN) ? shared_v_v_loaded : 1'd0)),
 .bus_v_w_loaded(((stage==HCTX || stage==HIDDEN) ? shared_v_w_loaded : 1'd0))
);

cross_sample_unit_v22_client u_pk(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==PKEXP),
 .mode_shake256(b!=32),
 .msg_len({8'd0,b}),
 .dsc(dsc_sk+16'd1),
 .field0(2'd1),
 .nonzero0(1'b0),
 .count0(pg?{1'b0,w_words}:{1'b0,v_words}),
 .budget0(pg?w_budget:v_budget),
 .field1(2'd2),
 .nonzero1(1'b0),
 .count1(pg?{1'b0,v_words}:16'd0),
 .budget1(pg?v_budget:16'd0),
 .tail_len(16'd0),
 .in_data(feed_data[7:0]),
 .in_valid(iv && stage==PKEXP),
 .in_ready(pk_ir),
 .sample_data(pk_od),
 .sample_valid(pk_ov),
 .sample_ready(pk_or),
 .sample_segment(pk_seg),
 .tail_data(),
 .tail_valid(),
 .tail_ready(1'b1),
 .busy(),
 .done(pk_done),
 .error(pk_error),
 .xof_start(pk_x_start),
 .xof_mode_shake256(pk_x_mode_shake256),
 .xof_msg_len(pk_x_msg_len),
 .xof_out_len(pk_x_out_len),
 .xof_dsc(pk_x_dsc),
 .xof_in_data(pk_x_in_data),
 .xof_in_valid(pk_x_in_valid),
 .xof_out_ready(pk_x_out_ready),
 .xof_in_ready(((stage==PKEXP) ? shared_x_in_ready : 1'd0)),
 .xof_out_data(((stage==PKEXP) ? shared_x_out_data : 8'd0)),
 .xof_out_valid(((stage==PKEXP) ? shared_x_out_valid : 1'd0)),
 .xof_busy(((stage==PKEXP) ? shared_x_busy : 1'd0)),
 .xof_done(((stage==PKEXP) ? shared_x_done : 1'd0)),
 .xof_error(((stage==PKEXP) ? shared_x_error : 1'd0))
);

cross_verify_digest_client u_dg(
 .clk(clk),
 .rst_n(core_rst_n),
 .start(launch && stage==DIGEST),
 .profile(pid),
 .checks_ok(1'b1),
 .in_data(feed_data[15:0]),
 .in_valid(iv && stage==DIGEST),
 .in_ready(d_ir),
 .out_kind(),
 .out_index(),
 .out_data(),
 .out_valid(),
 .out_ready(1'b1),
 .busy(),
 .done(d_done),
 .error(d_error),
 .verified(d_verified),
 .match_cmt(d_mc),
 .match_chall2(d_md),
 .xof_abort(digest_abort),
 .xof_start(dg_x_start),
 .xof_mode_shake256(dg_x_mode_shake256),
 .xof_msg_len(dg_x_msg_len),
 .xof_out_len(dg_x_out_len),
 .xof_dsc(dg_x_dsc),
 .xof_in_data(dg_x_in_data),
 .xof_in_valid(dg_x_in_valid),
 .xof_out_ready(dg_x_out_ready),
 .xof_in_ready(((stage==DIGEST) ? shared_x_in_ready : 1'd0)),
 .xof_out_data(((stage==DIGEST) ? shared_x_out_data : 8'd0)),
 .xof_out_valid(((stage==DIGEST) ? shared_x_out_valid : 1'd0)),
 .xof_busy(((stage==DIGEST) ? shared_x_busy : 1'd0)),
 .xof_done(((stage==DIGEST) ? shared_x_done : 1'd0)),
 .xof_error(((stage==DIGEST) ? shared_x_error : 1'd0))
);

cross_shake_dsc #(.MSG_W(18)) u_shared_x(
 .clk(clk),
 .rst_n(shared_x_rst_n),
 .start(shared_x_start),
 .mode_shake256(shared_x_mode_shake256),
 .msg_len(shared_x_msg_len),
 .out_len(shared_x_out_len),
 .dsc(shared_x_dsc),
 .in_data(shared_x_in_data),
 .in_valid(shared_x_in_valid),
 .out_ready(shared_x_out_ready),
 .in_ready(shared_x_in_ready),
 .out_data(shared_x_out_data),
 .out_valid(shared_x_out_valid),
 .busy(shared_x_busy),
 .done(shared_x_done),
 .error(shared_x_error)
);

cross_tree_memory u_shared_m(
 .clk(clk),
 .rst_n(shared_m_rst_n),
 .wr_valid(shared_m_wr_valid),
 .wr_bank(shared_m_wr_bank),
 .wr_node(shared_m_wr_node),
 .wr_word(shared_m_wr_word),
 .wr_data(shared_m_wr_data),
 .rd_valid(shared_m_rd_valid),
 .rd_bank(shared_m_rd_bank),
 .rd_node(shared_m_rd_node),
 .rd_word(shared_m_rd_word),
 .rsp_ready(shared_m_rsp_ready),
 .wr_ready(shared_m_wr_ready),
 .wr_error(shared_m_wr_error),
 .rd_ready(shared_m_rd_ready),
 .rsp_valid(shared_m_rsp_valid),
 .rsp_data(shared_m_rsp_data),
 .rsp_error(shared_m_rsp_error)
);

wire [1:0] af,ao;
wire [8:0] aa,ab,ar;
wire av;
cross_arithmetic_unit_timing alu(clk,af,ao,aa,ab,ar,av);
cross_vector_engine u_shared_v(
 .clk(clk),
 .rst_n(shared_v_rst_n),
 .start(shared_v_start),
 .cmd(shared_v_cmd),
 .profile(shared_v_profile),
 .field_sel(shared_v_field_sel),
 .length(shared_v_length),
 .in_a(shared_v_in_a),
 .in_b(shared_v_in_b),
 .in_valid(shared_v_in_valid),
 .out_ready(shared_v_out_ready),
 .in_ready(shared_v_in_ready),
 .out_data(shared_v_out_data),
 .out_index(shared_v_out_index),
 .out_valid(shared_v_out_valid),
 .busy(shared_v_busy),
 .done(shared_v_done),
 .error(shared_v_error),
 .v_loaded(shared_v_v_loaded),
 .w_loaded(shared_v_w_loaded),
 .arith_field(af),
 .arith_op(ao),
 .arith_a(aa),
 .arith_b(ab),
 .arith_result(ar),
 .arith_valid(av)
);

