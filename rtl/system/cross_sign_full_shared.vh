wire  init_dp_rst_n;
wire  round_dp_rst_n;
wire  chall1_dp_rst_n;
wire  disclosure_dp_rst_n;
wire shared_rst_n;
assign shared_rst_n=(owner==2'd0) ? init_dp_rst_n : (owner==2'd1) ? round_dp_rst_n : (owner==2'd2) ? chall1_dp_rst_n : (owner==2'd3) ? disclosure_dp_rst_n : core_rst_n;
wire [1:0] dp_request_owner;
wire [1:0] init_dp_request_owner;
wire [1:0] round_dp_request_owner;
wire [1:0] chall1_dp_request_owner;
wire [1:0] disclosure_dp_request_owner;
assign dp_request_owner=(owner==2'd0) ? init_dp_request_owner : (owner==2'd1) ? round_dp_request_owner : (owner==2'd2) ? chall1_dp_request_owner : (owner==2'd3) ? disclosure_dp_request_owner : 0;
wire [1:0] dp_resource_owner;
wire  dp_locked;
wire [3:0] dp_accepted_start;
wire [3:0] dp_rejected_start;
wire  dp_sample_start;
wire  init_dp_sample_start;
wire  round_dp_sample_start;
wire  chall1_dp_sample_start;
assign dp_sample_start=(owner==2'd0) ? init_dp_sample_start : (owner==2'd1) ? round_dp_sample_start : (owner==2'd2) ? chall1_dp_sample_start : 0;
wire  dp_sample_mode_shake256;
wire  init_dp_sample_mode_shake256;
wire  round_dp_sample_mode_shake256;
wire  chall1_dp_sample_mode_shake256;
assign dp_sample_mode_shake256=(owner==2'd0) ? init_dp_sample_mode_shake256 : (owner==2'd1) ? round_dp_sample_mode_shake256 : (owner==2'd2) ? chall1_dp_sample_mode_shake256 : 0;
wire [15:0] dp_sample_msg_len;
wire [15:0] init_dp_sample_msg_len;
wire [15:0] round_dp_sample_msg_len;
wire [15:0] chall1_dp_sample_msg_len;
assign dp_sample_msg_len=(owner==2'd0) ? init_dp_sample_msg_len : (owner==2'd1) ? round_dp_sample_msg_len : (owner==2'd2) ? chall1_dp_sample_msg_len : 0;
wire [15:0] dp_sample_dsc;
wire [15:0] init_dp_sample_dsc;
wire [15:0] round_dp_sample_dsc;
wire [15:0] chall1_dp_sample_dsc;
assign dp_sample_dsc=(owner==2'd0) ? init_dp_sample_dsc : (owner==2'd1) ? round_dp_sample_dsc : (owner==2'd2) ? chall1_dp_sample_dsc : 0;
wire [1:0] dp_sample_field0;
wire [1:0] init_dp_sample_field0;
wire [1:0] round_dp_sample_field0;
wire [1:0] chall1_dp_sample_field0;
assign dp_sample_field0=(owner==2'd0) ? init_dp_sample_field0 : (owner==2'd1) ? round_dp_sample_field0 : (owner==2'd2) ? chall1_dp_sample_field0 : 0;
wire  dp_sample_nonzero0;
wire  init_dp_sample_nonzero0;
wire  round_dp_sample_nonzero0;
wire  chall1_dp_sample_nonzero0;
assign dp_sample_nonzero0=(owner==2'd0) ? init_dp_sample_nonzero0 : (owner==2'd1) ? round_dp_sample_nonzero0 : (owner==2'd2) ? chall1_dp_sample_nonzero0 : 0;
wire [15:0] dp_sample_count0;
wire [15:0] init_dp_sample_count0;
wire [15:0] round_dp_sample_count0;
wire [15:0] chall1_dp_sample_count0;
assign dp_sample_count0=(owner==2'd0) ? init_dp_sample_count0 : (owner==2'd1) ? round_dp_sample_count0 : (owner==2'd2) ? chall1_dp_sample_count0 : 0;
wire [15:0] dp_sample_budget0;
wire [15:0] init_dp_sample_budget0;
wire [15:0] round_dp_sample_budget0;
wire [15:0] chall1_dp_sample_budget0;
assign dp_sample_budget0=(owner==2'd0) ? init_dp_sample_budget0 : (owner==2'd1) ? round_dp_sample_budget0 : (owner==2'd2) ? chall1_dp_sample_budget0 : 0;
wire [1:0] dp_sample_field1;
wire [1:0] init_dp_sample_field1;
wire [1:0] round_dp_sample_field1;
wire [1:0] chall1_dp_sample_field1;
assign dp_sample_field1=(owner==2'd0) ? init_dp_sample_field1 : (owner==2'd1) ? round_dp_sample_field1 : (owner==2'd2) ? chall1_dp_sample_field1 : 0;
wire  dp_sample_nonzero1;
wire  init_dp_sample_nonzero1;
wire  round_dp_sample_nonzero1;
wire  chall1_dp_sample_nonzero1;
assign dp_sample_nonzero1=(owner==2'd0) ? init_dp_sample_nonzero1 : (owner==2'd1) ? round_dp_sample_nonzero1 : (owner==2'd2) ? chall1_dp_sample_nonzero1 : 0;
wire [15:0] dp_sample_count1;
wire [15:0] init_dp_sample_count1;
wire [15:0] round_dp_sample_count1;
wire [15:0] chall1_dp_sample_count1;
assign dp_sample_count1=(owner==2'd0) ? init_dp_sample_count1 : (owner==2'd1) ? round_dp_sample_count1 : (owner==2'd2) ? chall1_dp_sample_count1 : 0;
wire [15:0] dp_sample_budget1;
wire [15:0] init_dp_sample_budget1;
wire [15:0] round_dp_sample_budget1;
wire [15:0] chall1_dp_sample_budget1;
assign dp_sample_budget1=(owner==2'd0) ? init_dp_sample_budget1 : (owner==2'd1) ? round_dp_sample_budget1 : (owner==2'd2) ? chall1_dp_sample_budget1 : 0;
wire [15:0] dp_sample_tail_len;
wire [15:0] init_dp_sample_tail_len;
wire [15:0] round_dp_sample_tail_len;
wire [15:0] chall1_dp_sample_tail_len;
assign dp_sample_tail_len=(owner==2'd0) ? init_dp_sample_tail_len : (owner==2'd1) ? round_dp_sample_tail_len : (owner==2'd2) ? chall1_dp_sample_tail_len : 0;
wire [7:0] dp_sample_in_data;
wire [7:0] init_dp_sample_in_data;
wire [7:0] round_dp_sample_in_data;
wire [7:0] chall1_dp_sample_in_data;
assign dp_sample_in_data=(owner==2'd0) ? init_dp_sample_in_data : (owner==2'd1) ? round_dp_sample_in_data : (owner==2'd2) ? chall1_dp_sample_in_data : 0;
wire  dp_sample_in_valid;
wire  init_dp_sample_in_valid;
wire  round_dp_sample_in_valid;
wire  chall1_dp_sample_in_valid;
assign dp_sample_in_valid=(owner==2'd0) ? init_dp_sample_in_valid : (owner==2'd1) ? round_dp_sample_in_valid : (owner==2'd2) ? chall1_dp_sample_in_valid : 0;
wire  dp_sample_in_ready;
wire [8:0] dp_sample_data;
wire  dp_sample_valid;
wire  dp_sample_ready;
wire  init_dp_sample_ready;
wire  round_dp_sample_ready;
wire  chall1_dp_sample_ready;
assign dp_sample_ready=(owner==2'd0) ? init_dp_sample_ready : (owner==2'd1) ? round_dp_sample_ready : (owner==2'd2) ? chall1_dp_sample_ready : 0;
wire  dp_sample_segment;
wire [7:0] dp_sample_tail_data;
wire  dp_sample_tail_valid;
wire  dp_sample_tail_ready;
wire  init_dp_sample_tail_ready;
wire  round_dp_sample_tail_ready;
wire  chall1_dp_sample_tail_ready;
assign dp_sample_tail_ready=(owner==2'd0) ? init_dp_sample_tail_ready : (owner==2'd1) ? round_dp_sample_tail_ready : (owner==2'd2) ? chall1_dp_sample_tail_ready : 0;
wire  dp_sample_busy;
wire  dp_sample_done;
wire  dp_sample_error;
wire  dp_challenge_start;
wire  init_dp_challenge_start;
wire  round_dp_challenge_start;
wire  chall1_dp_challenge_start;
assign dp_challenge_start=(owner==2'd0) ? init_dp_challenge_start : (owner==2'd1) ? round_dp_challenge_start : (owner==2'd2) ? chall1_dp_challenge_start : 0;
wire  dp_challenge_mode_shake256;
wire  init_dp_challenge_mode_shake256;
wire  round_dp_challenge_mode_shake256;
wire  chall1_dp_challenge_mode_shake256;
assign dp_challenge_mode_shake256=(owner==2'd0) ? init_dp_challenge_mode_shake256 : (owner==2'd1) ? round_dp_challenge_mode_shake256 : (owner==2'd2) ? chall1_dp_challenge_mode_shake256 : 0;
wire [15:0] dp_challenge_msg_len;
wire [15:0] init_dp_challenge_msg_len;
wire [15:0] round_dp_challenge_msg_len;
wire [15:0] chall1_dp_challenge_msg_len;
assign dp_challenge_msg_len=(owner==2'd0) ? init_dp_challenge_msg_len : (owner==2'd1) ? round_dp_challenge_msg_len : (owner==2'd2) ? chall1_dp_challenge_msg_len : 0;
wire [9:0] dp_challenge_length_t;
wire [9:0] init_dp_challenge_length_t;
wire [9:0] round_dp_challenge_length_t;
wire [9:0] chall1_dp_challenge_length_t;
assign dp_challenge_length_t=(owner==2'd0) ? init_dp_challenge_length_t : (owner==2'd1) ? round_dp_challenge_length_t : (owner==2'd2) ? chall1_dp_challenge_length_t : 0;
wire [9:0] dp_challenge_weight_w;
wire [9:0] init_dp_challenge_weight_w;
wire [9:0] round_dp_challenge_weight_w;
wire [9:0] chall1_dp_challenge_weight_w;
assign dp_challenge_weight_w=(owner==2'd0) ? init_dp_challenge_weight_w : (owner==2'd1) ? round_dp_challenge_weight_w : (owner==2'd2) ? chall1_dp_challenge_weight_w : 0;
wire [15:0] dp_challenge_byte_budget;
wire [15:0] init_dp_challenge_byte_budget;
wire [15:0] round_dp_challenge_byte_budget;
wire [15:0] chall1_dp_challenge_byte_budget;
assign dp_challenge_byte_budget=(owner==2'd0) ? init_dp_challenge_byte_budget : (owner==2'd1) ? round_dp_challenge_byte_budget : (owner==2'd2) ? chall1_dp_challenge_byte_budget : 0;
wire [7:0] dp_challenge_in_data;
wire [7:0] init_dp_challenge_in_data;
wire [7:0] round_dp_challenge_in_data;
wire [7:0] chall1_dp_challenge_in_data;
assign dp_challenge_in_data=(owner==2'd0) ? init_dp_challenge_in_data : (owner==2'd1) ? round_dp_challenge_in_data : (owner==2'd2) ? chall1_dp_challenge_in_data : 0;
wire  dp_challenge_in_valid;
wire  init_dp_challenge_in_valid;
wire  round_dp_challenge_in_valid;
wire  chall1_dp_challenge_in_valid;
assign dp_challenge_in_valid=(owner==2'd0) ? init_dp_challenge_in_valid : (owner==2'd1) ? round_dp_challenge_in_valid : (owner==2'd2) ? chall1_dp_challenge_in_valid : 0;
wire  dp_challenge_in_ready;
wire  dp_challenge_out_bit;
wire [9:0] dp_challenge_out_index;
wire  dp_challenge_out_valid;
wire  dp_challenge_out_ready;
wire  init_dp_challenge_out_ready;
wire  round_dp_challenge_out_ready;
wire  chall1_dp_challenge_out_ready;
assign dp_challenge_out_ready=(owner==2'd0) ? init_dp_challenge_out_ready : (owner==2'd1) ? round_dp_challenge_out_ready : (owner==2'd2) ? chall1_dp_challenge_out_ready : 0;
wire  dp_challenge_busy;
wire  dp_challenge_done;
wire  dp_challenge_error;
wire [1:0] dp_tree_request_owner;
wire [1:0] init_dp_tree_request_owner;
wire [1:0] round_dp_tree_request_owner;
wire [1:0] chall1_dp_tree_request_owner;
wire [1:0] disclosure_dp_tree_request_owner;
assign dp_tree_request_owner=(owner==2'd0) ? init_dp_tree_request_owner : (owner==2'd1) ? round_dp_tree_request_owner : (owner==2'd2) ? chall1_dp_tree_request_owner : (owner==2'd3) ? disclosure_dp_tree_request_owner : 0;
wire [1:0] dp_tree_resource_owner;
wire  dp_tree_locked;
wire  dp_seed_start;
wire  init_dp_seed_start;
wire  round_dp_seed_start;
wire  chall1_dp_seed_start;
wire  disclosure_dp_seed_start;
assign dp_seed_start=(owner==2'd0) ? init_dp_seed_start : (owner==2'd1) ? round_dp_seed_start : (owner==2'd2) ? chall1_dp_seed_start : (owner==2'd3) ? disclosure_dp_seed_start : 0;
wire [4:0] dp_seed_profile;
wire [4:0] init_dp_seed_profile;
wire [4:0] round_dp_seed_profile;
wire [4:0] chall1_dp_seed_profile;
wire [4:0] disclosure_dp_seed_profile;
assign dp_seed_profile=(owner==2'd0) ? init_dp_seed_profile : (owner==2'd1) ? round_dp_seed_profile : (owner==2'd2) ? chall1_dp_seed_profile : (owner==2'd3) ? disclosure_dp_seed_profile : 0;
wire [7:0] dp_seed_in_data;
wire [7:0] init_dp_seed_in_data;
wire [7:0] round_dp_seed_in_data;
wire [7:0] chall1_dp_seed_in_data;
wire [7:0] disclosure_dp_seed_in_data;
assign dp_seed_in_data=(owner==2'd0) ? init_dp_seed_in_data : (owner==2'd1) ? round_dp_seed_in_data : (owner==2'd2) ? chall1_dp_seed_in_data : (owner==2'd3) ? disclosure_dp_seed_in_data : 0;
wire  dp_seed_in_valid;
wire  init_dp_seed_in_valid;
wire  round_dp_seed_in_valid;
wire  chall1_dp_seed_in_valid;
wire  disclosure_dp_seed_in_valid;
assign dp_seed_in_valid=(owner==2'd0) ? init_dp_seed_in_valid : (owner==2'd1) ? round_dp_seed_in_valid : (owner==2'd2) ? chall1_dp_seed_in_valid : (owner==2'd3) ? disclosure_dp_seed_in_valid : 0;
wire  dp_seed_in_ready;
wire [31:0] dp_seed_out_data;
wire [9:0] dp_seed_out_leaf;
wire [3:0] dp_seed_out_word;
wire  dp_seed_out_valid;
wire  dp_seed_out_ready;
wire  init_dp_seed_out_ready;
wire  round_dp_seed_out_ready;
wire  chall1_dp_seed_out_ready;
wire  disclosure_dp_seed_out_ready;
assign dp_seed_out_ready=(owner==2'd0) ? init_dp_seed_out_ready : (owner==2'd1) ? round_dp_seed_out_ready : (owner==2'd2) ? chall1_dp_seed_out_ready : (owner==2'd3) ? disclosure_dp_seed_out_ready : 0;
wire  dp_seed_busy;
wire  dp_seed_done;
wire  dp_seed_error;
wire  dp_merkle_start;
wire  init_dp_merkle_start;
wire  round_dp_merkle_start;
wire  chall1_dp_merkle_start;
wire  disclosure_dp_merkle_start;
assign dp_merkle_start=(owner==2'd0) ? init_dp_merkle_start : (owner==2'd1) ? round_dp_merkle_start : (owner==2'd2) ? chall1_dp_merkle_start : (owner==2'd3) ? disclosure_dp_merkle_start : 0;
wire [4:0] dp_merkle_profile;
wire [4:0] init_dp_merkle_profile;
wire [4:0] round_dp_merkle_profile;
wire [4:0] chall1_dp_merkle_profile;
wire [4:0] disclosure_dp_merkle_profile;
assign dp_merkle_profile=(owner==2'd0) ? init_dp_merkle_profile : (owner==2'd1) ? round_dp_merkle_profile : (owner==2'd2) ? chall1_dp_merkle_profile : (owner==2'd3) ? disclosure_dp_merkle_profile : 0;
wire [31:0] dp_merkle_in_data;
wire [31:0] init_dp_merkle_in_data;
wire [31:0] round_dp_merkle_in_data;
wire [31:0] chall1_dp_merkle_in_data;
wire [31:0] disclosure_dp_merkle_in_data;
assign dp_merkle_in_data=(owner==2'd0) ? init_dp_merkle_in_data : (owner==2'd1) ? round_dp_merkle_in_data : (owner==2'd2) ? chall1_dp_merkle_in_data : (owner==2'd3) ? disclosure_dp_merkle_in_data : 0;
wire  dp_merkle_in_valid;
wire  init_dp_merkle_in_valid;
wire  round_dp_merkle_in_valid;
wire  chall1_dp_merkle_in_valid;
wire  disclosure_dp_merkle_in_valid;
assign dp_merkle_in_valid=(owner==2'd0) ? init_dp_merkle_in_valid : (owner==2'd1) ? round_dp_merkle_in_valid : (owner==2'd2) ? chall1_dp_merkle_in_valid : (owner==2'd3) ? disclosure_dp_merkle_in_valid : 0;
wire  dp_merkle_in_ready;
wire [31:0] dp_merkle_out_data;
wire [3:0] dp_merkle_out_word;
wire  dp_merkle_out_valid;
wire  dp_merkle_out_ready;
wire  init_dp_merkle_out_ready;
wire  round_dp_merkle_out_ready;
wire  chall1_dp_merkle_out_ready;
wire  disclosure_dp_merkle_out_ready;
assign dp_merkle_out_ready=(owner==2'd0) ? init_dp_merkle_out_ready : (owner==2'd1) ? round_dp_merkle_out_ready : (owner==2'd2) ? chall1_dp_merkle_out_ready : (owner==2'd3) ? disclosure_dp_merkle_out_ready : 0;
wire  dp_merkle_busy;
wire  dp_merkle_done;
wire  dp_merkle_error;
wire  dp_disclosure_start;
wire  init_dp_disclosure_start;
wire  round_dp_disclosure_start;
wire  chall1_dp_disclosure_start;
wire  disclosure_dp_disclosure_start;
assign dp_disclosure_start=(owner==2'd0) ? init_dp_disclosure_start : (owner==2'd1) ? round_dp_disclosure_start : (owner==2'd2) ? chall1_dp_disclosure_start : (owner==2'd3) ? disclosure_dp_disclosure_start : 0;
wire [1:0] dp_disclosure_op;
wire [1:0] init_dp_disclosure_op;
wire [1:0] round_dp_disclosure_op;
wire [1:0] chall1_dp_disclosure_op;
wire [1:0] disclosure_dp_disclosure_op;
assign dp_disclosure_op=(owner==2'd0) ? init_dp_disclosure_op : (owner==2'd1) ? round_dp_disclosure_op : (owner==2'd2) ? chall1_dp_disclosure_op : (owner==2'd3) ? disclosure_dp_disclosure_op : 0;
wire [4:0] dp_disclosure_profile;
wire [4:0] init_dp_disclosure_profile;
wire [4:0] round_dp_disclosure_profile;
wire [4:0] chall1_dp_disclosure_profile;
wire [4:0] disclosure_dp_disclosure_profile;
assign dp_disclosure_profile=(owner==2'd0) ? init_dp_disclosure_profile : (owner==2'd1) ? round_dp_disclosure_profile : (owner==2'd2) ? chall1_dp_disclosure_profile : (owner==2'd3) ? disclosure_dp_disclosure_profile : 0;
wire [511:0] dp_disclosure_salt;
wire [511:0] init_dp_disclosure_salt;
wire [511:0] round_dp_disclosure_salt;
wire [511:0] chall1_dp_disclosure_salt;
wire [511:0] disclosure_dp_disclosure_salt;
assign dp_disclosure_salt=(owner==2'd0) ? init_dp_disclosure_salt : (owner==2'd1) ? round_dp_disclosure_salt : (owner==2'd2) ? chall1_dp_disclosure_salt : (owner==2'd3) ? disclosure_dp_disclosure_salt : 0;
wire [15:0] dp_disclosure_payload_words;
wire [15:0] init_dp_disclosure_payload_words;
wire [15:0] round_dp_disclosure_payload_words;
wire [15:0] chall1_dp_disclosure_payload_words;
wire [15:0] disclosure_dp_disclosure_payload_words;
assign dp_disclosure_payload_words=(owner==2'd0) ? init_dp_disclosure_payload_words : (owner==2'd1) ? round_dp_disclosure_payload_words : (owner==2'd2) ? chall1_dp_disclosure_payload_words : (owner==2'd3) ? disclosure_dp_disclosure_payload_words : 0;
wire  dp_disclosure_challenge_bit;
wire  init_dp_disclosure_challenge_bit;
wire  round_dp_disclosure_challenge_bit;
wire  chall1_dp_disclosure_challenge_bit;
wire  disclosure_dp_disclosure_challenge_bit;
assign dp_disclosure_challenge_bit=(owner==2'd0) ? init_dp_disclosure_challenge_bit : (owner==2'd1) ? round_dp_disclosure_challenge_bit : (owner==2'd2) ? chall1_dp_disclosure_challenge_bit : (owner==2'd3) ? disclosure_dp_disclosure_challenge_bit : 0;
wire  dp_disclosure_challenge_valid;
wire  init_dp_disclosure_challenge_valid;
wire  round_dp_disclosure_challenge_valid;
wire  chall1_dp_disclosure_challenge_valid;
wire  disclosure_dp_disclosure_challenge_valid;
assign dp_disclosure_challenge_valid=(owner==2'd0) ? init_dp_disclosure_challenge_valid : (owner==2'd1) ? round_dp_disclosure_challenge_valid : (owner==2'd2) ? chall1_dp_disclosure_challenge_valid : (owner==2'd3) ? disclosure_dp_disclosure_challenge_valid : 0;
wire  dp_disclosure_challenge_ready;
wire [31:0] dp_disclosure_in_data;
wire [31:0] init_dp_disclosure_in_data;
wire [31:0] round_dp_disclosure_in_data;
wire [31:0] chall1_dp_disclosure_in_data;
wire [31:0] disclosure_dp_disclosure_in_data;
assign dp_disclosure_in_data=(owner==2'd0) ? init_dp_disclosure_in_data : (owner==2'd1) ? round_dp_disclosure_in_data : (owner==2'd2) ? chall1_dp_disclosure_in_data : (owner==2'd3) ? disclosure_dp_disclosure_in_data : 0;
wire  dp_disclosure_in_valid;
wire  init_dp_disclosure_in_valid;
wire  round_dp_disclosure_in_valid;
wire  chall1_dp_disclosure_in_valid;
wire  disclosure_dp_disclosure_in_valid;
assign dp_disclosure_in_valid=(owner==2'd0) ? init_dp_disclosure_in_valid : (owner==2'd1) ? round_dp_disclosure_in_valid : (owner==2'd2) ? chall1_dp_disclosure_in_valid : (owner==2'd3) ? disclosure_dp_disclosure_in_valid : 0;
wire  dp_disclosure_in_ready;
wire [31:0] dp_disclosure_out_data;
wire  dp_disclosure_out_valid;
wire  dp_disclosure_out_ready;
wire  init_dp_disclosure_out_ready;
wire  round_dp_disclosure_out_ready;
wire  chall1_dp_disclosure_out_ready;
wire  disclosure_dp_disclosure_out_ready;
assign dp_disclosure_out_ready=(owner==2'd0) ? init_dp_disclosure_out_ready : (owner==2'd1) ? round_dp_disclosure_out_ready : (owner==2'd2) ? chall1_dp_disclosure_out_ready : (owner==2'd3) ? disclosure_dp_disclosure_out_ready : 0;
wire [10:0] dp_disclosure_out_node;
wire [3:0] dp_disclosure_out_word;
wire  dp_disclosure_busy;
wire  dp_disclosure_done;
wire  dp_disclosure_error;
wire [10:0] dp_disclosure_published_count;
wire  dp_raw_start;
wire  init_dp_raw_start;
wire  round_dp_raw_start;
wire  chall1_dp_raw_start;
assign dp_raw_start=(owner==2'd0) ? init_dp_raw_start : (owner==2'd1) ? round_dp_raw_start : (owner==2'd2) ? chall1_dp_raw_start : 0;
wire  dp_raw_mode_shake256;
wire  init_dp_raw_mode_shake256;
wire  round_dp_raw_mode_shake256;
wire  chall1_dp_raw_mode_shake256;
assign dp_raw_mode_shake256=(owner==2'd0) ? init_dp_raw_mode_shake256 : (owner==2'd1) ? round_dp_raw_mode_shake256 : (owner==2'd2) ? chall1_dp_raw_mode_shake256 : 0;
wire [15:0] dp_raw_msg_len;
wire [15:0] init_dp_raw_msg_len;
wire [15:0] round_dp_raw_msg_len;
wire [15:0] chall1_dp_raw_msg_len;
assign dp_raw_msg_len=(owner==2'd0) ? init_dp_raw_msg_len : (owner==2'd1) ? round_dp_raw_msg_len : (owner==2'd2) ? chall1_dp_raw_msg_len : 0;
wire [15:0] dp_raw_out_len;
wire [15:0] init_dp_raw_out_len;
wire [15:0] round_dp_raw_out_len;
wire [15:0] chall1_dp_raw_out_len;
assign dp_raw_out_len=(owner==2'd0) ? init_dp_raw_out_len : (owner==2'd1) ? round_dp_raw_out_len : (owner==2'd2) ? chall1_dp_raw_out_len : 0;
wire [15:0] dp_raw_dsc;
wire [15:0] init_dp_raw_dsc;
wire [15:0] round_dp_raw_dsc;
wire [15:0] chall1_dp_raw_dsc;
assign dp_raw_dsc=(owner==2'd0) ? init_dp_raw_dsc : (owner==2'd1) ? round_dp_raw_dsc : (owner==2'd2) ? chall1_dp_raw_dsc : 0;
wire [7:0] dp_raw_in_data;
wire [7:0] init_dp_raw_in_data;
wire [7:0] round_dp_raw_in_data;
wire [7:0] chall1_dp_raw_in_data;
assign dp_raw_in_data=(owner==2'd0) ? init_dp_raw_in_data : (owner==2'd1) ? round_dp_raw_in_data : (owner==2'd2) ? chall1_dp_raw_in_data : 0;
wire  dp_raw_in_valid;
wire  init_dp_raw_in_valid;
wire  round_dp_raw_in_valid;
wire  chall1_dp_raw_in_valid;
assign dp_raw_in_valid=(owner==2'd0) ? init_dp_raw_in_valid : (owner==2'd1) ? round_dp_raw_in_valid : (owner==2'd2) ? chall1_dp_raw_in_valid : 0;
wire  dp_raw_in_ready;
wire [7:0] dp_raw_out_data;
wire  dp_raw_out_valid;
wire  dp_raw_out_ready;
wire  init_dp_raw_out_ready;
wire  round_dp_raw_out_ready;
wire  chall1_dp_raw_out_ready;
assign dp_raw_out_ready=(owner==2'd0) ? init_dp_raw_out_ready : (owner==2'd1) ? round_dp_raw_out_ready : (owner==2'd2) ? chall1_dp_raw_out_ready : 0;
wire  dp_raw_busy;
wire  dp_raw_done;
wire  dp_raw_error;
wire  dp_vec_start;
wire  init_dp_vec_start;
wire  round_dp_vec_start;
wire  chall1_dp_vec_start;
assign dp_vec_start=(owner==2'd0) ? init_dp_vec_start : (owner==2'd1) ? round_dp_vec_start : (owner==2'd2) ? chall1_dp_vec_start : 0;
wire [2:0] dp_vec_cmd;
wire [2:0] init_dp_vec_cmd;
wire [2:0] round_dp_vec_cmd;
wire [2:0] chall1_dp_vec_cmd;
assign dp_vec_cmd=(owner==2'd0) ? init_dp_vec_cmd : (owner==2'd1) ? round_dp_vec_cmd : (owner==2'd2) ? chall1_dp_vec_cmd : 0;
wire [4:0] dp_vec_profile;
wire [4:0] init_dp_vec_profile;
wire [4:0] round_dp_vec_profile;
wire [4:0] chall1_dp_vec_profile;
assign dp_vec_profile=(owner==2'd0) ? init_dp_vec_profile : (owner==2'd1) ? round_dp_vec_profile : (owner==2'd2) ? chall1_dp_vec_profile : 0;
wire [1:0] dp_vec_field_sel;
wire [1:0] init_dp_vec_field_sel;
wire [1:0] round_dp_vec_field_sel;
wire [1:0] chall1_dp_vec_field_sel;
assign dp_vec_field_sel=(owner==2'd0) ? init_dp_vec_field_sel : (owner==2'd1) ? round_dp_vec_field_sel : (owner==2'd2) ? chall1_dp_vec_field_sel : 0;
wire [7:0] dp_vec_length;
wire [7:0] init_dp_vec_length;
wire [7:0] round_dp_vec_length;
wire [7:0] chall1_dp_vec_length;
assign dp_vec_length=(owner==2'd0) ? init_dp_vec_length : (owner==2'd1) ? round_dp_vec_length : (owner==2'd2) ? chall1_dp_vec_length : 0;
wire [8:0] dp_vec_in_a;
wire [8:0] init_dp_vec_in_a;
wire [8:0] round_dp_vec_in_a;
wire [8:0] chall1_dp_vec_in_a;
assign dp_vec_in_a=(owner==2'd0) ? init_dp_vec_in_a : (owner==2'd1) ? round_dp_vec_in_a : (owner==2'd2) ? chall1_dp_vec_in_a : 0;
wire [8:0] dp_vec_in_b;
wire [8:0] init_dp_vec_in_b;
wire [8:0] round_dp_vec_in_b;
wire [8:0] chall1_dp_vec_in_b;
assign dp_vec_in_b=(owner==2'd0) ? init_dp_vec_in_b : (owner==2'd1) ? round_dp_vec_in_b : (owner==2'd2) ? chall1_dp_vec_in_b : 0;
wire  dp_vec_in_valid;
wire  init_dp_vec_in_valid;
wire  round_dp_vec_in_valid;
wire  chall1_dp_vec_in_valid;
assign dp_vec_in_valid=(owner==2'd0) ? init_dp_vec_in_valid : (owner==2'd1) ? round_dp_vec_in_valid : (owner==2'd2) ? chall1_dp_vec_in_valid : 0;
wire  dp_vec_in_ready;
wire [8:0] dp_vec_out_data;
wire [7:0] dp_vec_out_index;
wire  dp_vec_out_valid;
wire  dp_vec_out_ready;
wire  init_dp_vec_out_ready;
wire  round_dp_vec_out_ready;
wire  chall1_dp_vec_out_ready;
assign dp_vec_out_ready=(owner==2'd0) ? init_dp_vec_out_ready : (owner==2'd1) ? round_dp_vec_out_ready : (owner==2'd2) ? chall1_dp_vec_out_ready : 0;
wire  dp_vec_busy;
wire  dp_vec_done;
wire  dp_vec_error;
wire  dp_vec_v_loaded;
wire  dp_vec_w_loaded;
cross_sign_init_client u_init(
.clk(clk),
.rst_n(core_rst_n),
.start(init_start),
.profile(active_profile),
.in_data(feed_data[7:0]),
.in_valid(init_iv),
.in_ready(init_ir),
.out_data(init_od),
.out_kind(init_ok),
.out_index(init_oi),
.out_valid(init_ov),
.out_ready(init_or),
.busy(),
.done(init_done),
.error(init_error),
.bus_rst_n(init_dp_rst_n),
.bus_request_owner(init_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(init_dp_sample_start),
.bus_sample_mode_shake256(init_dp_sample_mode_shake256),
.bus_sample_msg_len(init_dp_sample_msg_len),
.bus_sample_dsc(init_dp_sample_dsc),
.bus_sample_field0(init_dp_sample_field0),
.bus_sample_nonzero0(init_dp_sample_nonzero0),
.bus_sample_count0(init_dp_sample_count0),
.bus_sample_budget0(init_dp_sample_budget0),
.bus_sample_field1(init_dp_sample_field1),
.bus_sample_nonzero1(init_dp_sample_nonzero1),
.bus_sample_count1(init_dp_sample_count1),
.bus_sample_budget1(init_dp_sample_budget1),
.bus_sample_tail_len(init_dp_sample_tail_len),
.bus_sample_in_data(init_dp_sample_in_data),
.bus_sample_in_valid(init_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(init_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(init_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(init_dp_challenge_start),
.bus_challenge_mode_shake256(init_dp_challenge_mode_shake256),
.bus_challenge_msg_len(init_dp_challenge_msg_len),
.bus_challenge_length_t(init_dp_challenge_length_t),
.bus_challenge_weight_w(init_dp_challenge_weight_w),
.bus_challenge_byte_budget(init_dp_challenge_byte_budget),
.bus_challenge_in_data(init_dp_challenge_in_data),
.bus_challenge_in_valid(init_dp_challenge_in_valid),
.bus_challenge_out_ready(init_dp_challenge_out_ready),
.bus_tree_request_owner(init_dp_tree_request_owner),
.bus_tree_locked(dp_tree_locked),
.bus_seed_start(init_dp_seed_start),
.bus_seed_profile(init_dp_seed_profile),
.bus_seed_in_data(init_dp_seed_in_data),
.bus_seed_in_valid(init_dp_seed_in_valid),
.bus_seed_in_ready(dp_seed_in_ready),
.bus_seed_out_data(dp_seed_out_data),
.bus_seed_out_leaf(dp_seed_out_leaf),
.bus_seed_out_word(dp_seed_out_word),
.bus_seed_out_valid(dp_seed_out_valid),
.bus_seed_out_ready(init_dp_seed_out_ready),
.bus_seed_busy(dp_seed_busy),
.bus_seed_done(dp_seed_done),
.bus_seed_error(dp_seed_error),
.bus_merkle_start(init_dp_merkle_start),
.bus_merkle_profile(init_dp_merkle_profile),
.bus_merkle_in_data(init_dp_merkle_in_data),
.bus_merkle_in_valid(init_dp_merkle_in_valid),
.bus_merkle_out_ready(init_dp_merkle_out_ready),
.bus_disclosure_start(init_dp_disclosure_start),
.bus_disclosure_op(init_dp_disclosure_op),
.bus_disclosure_profile(init_dp_disclosure_profile),
.bus_disclosure_salt(init_dp_disclosure_salt),
.bus_disclosure_payload_words(init_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(init_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(init_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(init_dp_disclosure_in_data),
.bus_disclosure_in_valid(init_dp_disclosure_in_valid),
.bus_disclosure_out_ready(init_dp_disclosure_out_ready),
.bus_raw_start(init_dp_raw_start),
.bus_raw_mode_shake256(init_dp_raw_mode_shake256),
.bus_raw_msg_len(init_dp_raw_msg_len),
.bus_raw_out_len(init_dp_raw_out_len),
.bus_raw_dsc(init_dp_raw_dsc),
.bus_raw_in_data(init_dp_raw_in_data),
.bus_raw_in_valid(init_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(init_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(init_dp_vec_start),
.bus_vec_cmd(init_dp_vec_cmd),
.bus_vec_profile(init_dp_vec_profile),
.bus_vec_field_sel(init_dp_vec_field_sel),
.bus_vec_length(init_dp_vec_length),
.bus_vec_in_a(init_dp_vec_in_a),
.bus_vec_in_b(init_dp_vec_in_b),
.bus_vec_in_valid(init_dp_vec_in_valid),
.bus_vec_in_ready(dp_vec_in_ready),
.bus_vec_out_data(dp_vec_out_data),
.bus_vec_out_index(dp_vec_out_index),
.bus_vec_out_valid(dp_vec_out_valid),
.bus_vec_out_ready(init_dp_vec_out_ready),
.bus_vec_busy(dp_vec_busy),
.bus_vec_done(dp_vec_done),
.bus_vec_error(dp_vec_error),
.bus_vec_v_loaded(dp_vec_v_loaded),
.bus_vec_w_loaded(dp_vec_w_loaded)
);
cross_sign_round_client u_round(
.clk(clk),
.rst_n(core_rst_n),
.start(round_start),
.profile(active_profile),
.in_data(feed_data[8:0]),
.in_valid(round_iv),
.in_ready(round_ir),
.out_data(round_od),
.out_kind(round_ok),
.out_index(round_oi),
.out_valid(round_ov),
.out_ready(round_or),
.busy(),
.done(round_done),
.error(round_error),
.load_context(stage==CTX),
.round_index(round_id),
.context_valid(round_context),
.bus_rst_n(round_dp_rst_n),
.bus_request_owner(round_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(round_dp_sample_start),
.bus_sample_mode_shake256(round_dp_sample_mode_shake256),
.bus_sample_msg_len(round_dp_sample_msg_len),
.bus_sample_dsc(round_dp_sample_dsc),
.bus_sample_field0(round_dp_sample_field0),
.bus_sample_nonzero0(round_dp_sample_nonzero0),
.bus_sample_count0(round_dp_sample_count0),
.bus_sample_budget0(round_dp_sample_budget0),
.bus_sample_field1(round_dp_sample_field1),
.bus_sample_nonzero1(round_dp_sample_nonzero1),
.bus_sample_count1(round_dp_sample_count1),
.bus_sample_budget1(round_dp_sample_budget1),
.bus_sample_tail_len(round_dp_sample_tail_len),
.bus_sample_in_data(round_dp_sample_in_data),
.bus_sample_in_valid(round_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(round_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(round_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(round_dp_challenge_start),
.bus_challenge_mode_shake256(round_dp_challenge_mode_shake256),
.bus_challenge_msg_len(round_dp_challenge_msg_len),
.bus_challenge_length_t(round_dp_challenge_length_t),
.bus_challenge_weight_w(round_dp_challenge_weight_w),
.bus_challenge_byte_budget(round_dp_challenge_byte_budget),
.bus_challenge_in_data(round_dp_challenge_in_data),
.bus_challenge_in_valid(round_dp_challenge_in_valid),
.bus_challenge_out_ready(round_dp_challenge_out_ready),
.bus_tree_request_owner(round_dp_tree_request_owner),
.bus_seed_start(round_dp_seed_start),
.bus_seed_profile(round_dp_seed_profile),
.bus_seed_in_data(round_dp_seed_in_data),
.bus_seed_in_valid(round_dp_seed_in_valid),
.bus_seed_out_ready(round_dp_seed_out_ready),
.bus_merkle_start(round_dp_merkle_start),
.bus_merkle_profile(round_dp_merkle_profile),
.bus_merkle_in_data(round_dp_merkle_in_data),
.bus_merkle_in_valid(round_dp_merkle_in_valid),
.bus_merkle_out_ready(round_dp_merkle_out_ready),
.bus_disclosure_start(round_dp_disclosure_start),
.bus_disclosure_op(round_dp_disclosure_op),
.bus_disclosure_profile(round_dp_disclosure_profile),
.bus_disclosure_salt(round_dp_disclosure_salt),
.bus_disclosure_payload_words(round_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(round_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(round_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(round_dp_disclosure_in_data),
.bus_disclosure_in_valid(round_dp_disclosure_in_valid),
.bus_disclosure_out_ready(round_dp_disclosure_out_ready),
.bus_raw_start(round_dp_raw_start),
.bus_raw_mode_shake256(round_dp_raw_mode_shake256),
.bus_raw_msg_len(round_dp_raw_msg_len),
.bus_raw_out_len(round_dp_raw_out_len),
.bus_raw_dsc(round_dp_raw_dsc),
.bus_raw_in_data(round_dp_raw_in_data),
.bus_raw_in_valid(round_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(round_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(round_dp_vec_start),
.bus_vec_cmd(round_dp_vec_cmd),
.bus_vec_profile(round_dp_vec_profile),
.bus_vec_field_sel(round_dp_vec_field_sel),
.bus_vec_length(round_dp_vec_length),
.bus_vec_in_a(round_dp_vec_in_a),
.bus_vec_in_b(round_dp_vec_in_b),
.bus_vec_in_valid(round_dp_vec_in_valid),
.bus_vec_in_ready(dp_vec_in_ready),
.bus_vec_out_data(dp_vec_out_data),
.bus_vec_out_index(dp_vec_out_index),
.bus_vec_out_valid(dp_vec_out_valid),
.bus_vec_out_ready(round_dp_vec_out_ready),
.bus_vec_busy(dp_vec_busy),
.bus_vec_done(dp_vec_done),
.bus_vec_error(dp_vec_error),
.bus_vec_v_loaded(dp_vec_v_loaded),
.bus_vec_w_loaded(dp_vec_w_loaded)
);
cross_sign_chall1_client u_chall1(
.clk(clk),
.rst_n(core_rst_n),
.start(chall1_start),
.profile(active_profile),
.in_data(feed_data),
.in_valid(chall1_iv),
.in_ready(chall1_ir),
.out_data(chall1_od),
.out_kind(chall1_ok),
.out_index(chall1_oi),
.out_valid(chall1_ov),
.out_ready(chall1_or),
.busy(),
.done(chall1_done),
.error(chall1_error),
.message_len(active_message_len),
.bus_rst_n(chall1_dp_rst_n),
.bus_request_owner(chall1_dp_request_owner),
.bus_resource_owner(dp_resource_owner),
.bus_locked(dp_locked),
.bus_accepted_start(dp_accepted_start),
.bus_rejected_start(dp_rejected_start),
.bus_sample_start(chall1_dp_sample_start),
.bus_sample_mode_shake256(chall1_dp_sample_mode_shake256),
.bus_sample_msg_len(chall1_dp_sample_msg_len),
.bus_sample_dsc(chall1_dp_sample_dsc),
.bus_sample_field0(chall1_dp_sample_field0),
.bus_sample_nonzero0(chall1_dp_sample_nonzero0),
.bus_sample_count0(chall1_dp_sample_count0),
.bus_sample_budget0(chall1_dp_sample_budget0),
.bus_sample_field1(chall1_dp_sample_field1),
.bus_sample_nonzero1(chall1_dp_sample_nonzero1),
.bus_sample_count1(chall1_dp_sample_count1),
.bus_sample_budget1(chall1_dp_sample_budget1),
.bus_sample_tail_len(chall1_dp_sample_tail_len),
.bus_sample_in_data(chall1_dp_sample_in_data),
.bus_sample_in_valid(chall1_dp_sample_in_valid),
.bus_sample_in_ready(dp_sample_in_ready),
.bus_sample_data(dp_sample_data),
.bus_sample_valid(dp_sample_valid),
.bus_sample_ready(chall1_dp_sample_ready),
.bus_sample_segment(dp_sample_segment),
.bus_sample_tail_ready(chall1_dp_sample_tail_ready),
.bus_sample_busy(dp_sample_busy),
.bus_sample_done(dp_sample_done),
.bus_sample_error(dp_sample_error),
.bus_challenge_start(chall1_dp_challenge_start),
.bus_challenge_mode_shake256(chall1_dp_challenge_mode_shake256),
.bus_challenge_msg_len(chall1_dp_challenge_msg_len),
.bus_challenge_length_t(chall1_dp_challenge_length_t),
.bus_challenge_weight_w(chall1_dp_challenge_weight_w),
.bus_challenge_byte_budget(chall1_dp_challenge_byte_budget),
.bus_challenge_in_data(chall1_dp_challenge_in_data),
.bus_challenge_in_valid(chall1_dp_challenge_in_valid),
.bus_challenge_out_ready(chall1_dp_challenge_out_ready),
.bus_tree_request_owner(chall1_dp_tree_request_owner),
.bus_tree_resource_owner(dp_tree_resource_owner),
.bus_tree_locked(dp_tree_locked),
.bus_seed_start(chall1_dp_seed_start),
.bus_seed_profile(chall1_dp_seed_profile),
.bus_seed_in_data(chall1_dp_seed_in_data),
.bus_seed_in_valid(chall1_dp_seed_in_valid),
.bus_seed_out_ready(chall1_dp_seed_out_ready),
.bus_merkle_start(chall1_dp_merkle_start),
.bus_merkle_profile(chall1_dp_merkle_profile),
.bus_merkle_in_data(chall1_dp_merkle_in_data),
.bus_merkle_in_valid(chall1_dp_merkle_in_valid),
.bus_merkle_in_ready(dp_merkle_in_ready),
.bus_merkle_out_data(dp_merkle_out_data),
.bus_merkle_out_word(dp_merkle_out_word),
.bus_merkle_out_valid(dp_merkle_out_valid),
.bus_merkle_out_ready(chall1_dp_merkle_out_ready),
.bus_merkle_busy(dp_merkle_busy),
.bus_merkle_done(dp_merkle_done),
.bus_merkle_error(dp_merkle_error),
.bus_disclosure_start(chall1_dp_disclosure_start),
.bus_disclosure_op(chall1_dp_disclosure_op),
.bus_disclosure_profile(chall1_dp_disclosure_profile),
.bus_disclosure_salt(chall1_dp_disclosure_salt),
.bus_disclosure_payload_words(chall1_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(chall1_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(chall1_dp_disclosure_challenge_valid),
.bus_disclosure_in_data(chall1_dp_disclosure_in_data),
.bus_disclosure_in_valid(chall1_dp_disclosure_in_valid),
.bus_disclosure_out_ready(chall1_dp_disclosure_out_ready),
.bus_raw_start(chall1_dp_raw_start),
.bus_raw_mode_shake256(chall1_dp_raw_mode_shake256),
.bus_raw_msg_len(chall1_dp_raw_msg_len),
.bus_raw_out_len(chall1_dp_raw_out_len),
.bus_raw_dsc(chall1_dp_raw_dsc),
.bus_raw_in_data(chall1_dp_raw_in_data),
.bus_raw_in_valid(chall1_dp_raw_in_valid),
.bus_raw_in_ready(dp_raw_in_ready),
.bus_raw_out_data(dp_raw_out_data),
.bus_raw_out_valid(dp_raw_out_valid),
.bus_raw_out_ready(chall1_dp_raw_out_ready),
.bus_raw_busy(dp_raw_busy),
.bus_raw_done(dp_raw_done),
.bus_raw_error(dp_raw_error),
.bus_vec_start(chall1_dp_vec_start),
.bus_vec_cmd(chall1_dp_vec_cmd),
.bus_vec_profile(chall1_dp_vec_profile),
.bus_vec_field_sel(chall1_dp_vec_field_sel),
.bus_vec_length(chall1_dp_vec_length),
.bus_vec_in_a(chall1_dp_vec_in_a),
.bus_vec_in_b(chall1_dp_vec_in_b),
.bus_vec_in_valid(chall1_dp_vec_in_valid),
.bus_vec_out_ready(chall1_dp_vec_out_ready)
);
cross_sign_disclosure_client u_disclosure(
.clk(clk),
.rst_n(core_rst_n),
.start(disclosure_start),
.profile(active_profile),
.in_data(feed_data),
.in_valid(disclosure_iv),
.in_ready(disclosure_ir),
.out_data(disclosure_od),
.out_kind(disclosure_ok),
.out_index(disclosure_oi),
.out_valid(disclosure_ov),
.out_ready(disclosure_or),
.busy(),
.done(disclosure_done),
.error(disclosure_error),
.bus_rst_n(disclosure_dp_rst_n),
.bus_request_owner(disclosure_dp_request_owner),
.bus_locked(dp_locked),
.bus_tree_request_owner(disclosure_dp_tree_request_owner),
.bus_tree_resource_owner(dp_tree_resource_owner),
.bus_seed_start(disclosure_dp_seed_start),
.bus_seed_profile(disclosure_dp_seed_profile),
.bus_seed_in_data(disclosure_dp_seed_in_data),
.bus_seed_in_valid(disclosure_dp_seed_in_valid),
.bus_seed_in_ready(dp_seed_in_ready),
.bus_seed_out_data(dp_seed_out_data),
.bus_seed_out_leaf(dp_seed_out_leaf),
.bus_seed_out_word(dp_seed_out_word),
.bus_seed_out_valid(dp_seed_out_valid),
.bus_seed_out_ready(disclosure_dp_seed_out_ready),
.bus_seed_busy(dp_seed_busy),
.bus_seed_done(dp_seed_done),
.bus_seed_error(dp_seed_error),
.bus_merkle_start(disclosure_dp_merkle_start),
.bus_merkle_profile(disclosure_dp_merkle_profile),
.bus_merkle_in_data(disclosure_dp_merkle_in_data),
.bus_merkle_in_valid(disclosure_dp_merkle_in_valid),
.bus_merkle_in_ready(dp_merkle_in_ready),
.bus_merkle_out_data(dp_merkle_out_data),
.bus_merkle_out_word(dp_merkle_out_word),
.bus_merkle_out_valid(dp_merkle_out_valid),
.bus_merkle_out_ready(disclosure_dp_merkle_out_ready),
.bus_merkle_busy(dp_merkle_busy),
.bus_merkle_done(dp_merkle_done),
.bus_merkle_error(dp_merkle_error),
.bus_disclosure_start(disclosure_dp_disclosure_start),
.bus_disclosure_op(disclosure_dp_disclosure_op),
.bus_disclosure_profile(disclosure_dp_disclosure_profile),
.bus_disclosure_salt(disclosure_dp_disclosure_salt),
.bus_disclosure_payload_words(disclosure_dp_disclosure_payload_words),
.bus_disclosure_challenge_bit(disclosure_dp_disclosure_challenge_bit),
.bus_disclosure_challenge_valid(disclosure_dp_disclosure_challenge_valid),
.bus_disclosure_challenge_ready(dp_disclosure_challenge_ready),
.bus_disclosure_in_data(disclosure_dp_disclosure_in_data),
.bus_disclosure_in_valid(disclosure_dp_disclosure_in_valid),
.bus_disclosure_out_data(dp_disclosure_out_data),
.bus_disclosure_out_valid(dp_disclosure_out_valid),
.bus_disclosure_out_ready(disclosure_dp_disclosure_out_ready),
.bus_disclosure_out_node(dp_disclosure_out_node),
.bus_disclosure_out_word(dp_disclosure_out_word),
.bus_disclosure_busy(dp_disclosure_busy),
.bus_disclosure_done(dp_disclosure_done),
.bus_disclosure_error(dp_disclosure_error),
.bus_disclosure_published_count(dp_disclosure_published_count)
);
cross_system_datapath u_shared(
.clk(clk),
.rst_n(shared_rst_n),
.request_owner(dp_request_owner),
.resource_owner(dp_resource_owner),
.locked(dp_locked),
.accepted_start(dp_accepted_start),
.rejected_start(dp_rejected_start),
.sample_start(dp_sample_start),
.sample_mode_shake256(dp_sample_mode_shake256),
.sample_msg_len(dp_sample_msg_len),
.sample_dsc(dp_sample_dsc),
.sample_field0(dp_sample_field0),
.sample_nonzero0(dp_sample_nonzero0),
.sample_count0(dp_sample_count0),
.sample_budget0(dp_sample_budget0),
.sample_field1(dp_sample_field1),
.sample_nonzero1(dp_sample_nonzero1),
.sample_count1(dp_sample_count1),
.sample_budget1(dp_sample_budget1),
.sample_tail_len(dp_sample_tail_len),
.sample_in_data(dp_sample_in_data),
.sample_in_valid(dp_sample_in_valid),
.sample_in_ready(dp_sample_in_ready),
.sample_data(dp_sample_data),
.sample_valid(dp_sample_valid),
.sample_ready(dp_sample_ready),
.sample_segment(dp_sample_segment),
.sample_tail_data(dp_sample_tail_data),
.sample_tail_valid(dp_sample_tail_valid),
.sample_tail_ready(dp_sample_tail_ready),
.sample_busy(dp_sample_busy),
.sample_done(dp_sample_done),
.sample_error(dp_sample_error),
.challenge_start(dp_challenge_start),
.challenge_mode_shake256(dp_challenge_mode_shake256),
.challenge_msg_len(dp_challenge_msg_len),
.challenge_length_t(dp_challenge_length_t),
.challenge_weight_w(dp_challenge_weight_w),
.challenge_byte_budget(dp_challenge_byte_budget),
.challenge_in_data(dp_challenge_in_data),
.challenge_in_valid(dp_challenge_in_valid),
.challenge_in_ready(dp_challenge_in_ready),
.challenge_out_bit(dp_challenge_out_bit),
.challenge_out_index(dp_challenge_out_index),
.challenge_out_valid(dp_challenge_out_valid),
.challenge_out_ready(dp_challenge_out_ready),
.challenge_busy(dp_challenge_busy),
.challenge_done(dp_challenge_done),
.challenge_error(dp_challenge_error),
.tree_request_owner(dp_tree_request_owner),
.tree_resource_owner(dp_tree_resource_owner),
.tree_locked(dp_tree_locked),
.seed_start(dp_seed_start),
.seed_profile(dp_seed_profile),
.seed_in_data(dp_seed_in_data),
.seed_in_valid(dp_seed_in_valid),
.seed_in_ready(dp_seed_in_ready),
.seed_out_data(dp_seed_out_data),
.seed_out_leaf(dp_seed_out_leaf),
.seed_out_word(dp_seed_out_word),
.seed_out_valid(dp_seed_out_valid),
.seed_out_ready(dp_seed_out_ready),
.seed_busy(dp_seed_busy),
.seed_done(dp_seed_done),
.seed_error(dp_seed_error),
.merkle_start(dp_merkle_start),
.merkle_profile(dp_merkle_profile),
.merkle_in_data(dp_merkle_in_data),
.merkle_in_valid(dp_merkle_in_valid),
.merkle_in_ready(dp_merkle_in_ready),
.merkle_out_data(dp_merkle_out_data),
.merkle_out_word(dp_merkle_out_word),
.merkle_out_valid(dp_merkle_out_valid),
.merkle_out_ready(dp_merkle_out_ready),
.merkle_busy(dp_merkle_busy),
.merkle_done(dp_merkle_done),
.merkle_error(dp_merkle_error),
.disclosure_start(dp_disclosure_start),
.disclosure_op(dp_disclosure_op),
.disclosure_profile(dp_disclosure_profile),
.disclosure_salt(dp_disclosure_salt),
.disclosure_payload_words(dp_disclosure_payload_words),
.disclosure_challenge_bit(dp_disclosure_challenge_bit),
.disclosure_challenge_valid(dp_disclosure_challenge_valid),
.disclosure_challenge_ready(dp_disclosure_challenge_ready),
.disclosure_in_data(dp_disclosure_in_data),
.disclosure_in_valid(dp_disclosure_in_valid),
.disclosure_in_ready(dp_disclosure_in_ready),
.disclosure_out_data(dp_disclosure_out_data),
.disclosure_out_valid(dp_disclosure_out_valid),
.disclosure_out_ready(dp_disclosure_out_ready),
.disclosure_out_node(dp_disclosure_out_node),
.disclosure_out_word(dp_disclosure_out_word),
.disclosure_busy(dp_disclosure_busy),
.disclosure_done(dp_disclosure_done),
.disclosure_error(dp_disclosure_error),
.disclosure_published_count(dp_disclosure_published_count),
.raw_start(dp_raw_start),
.raw_mode_shake256(dp_raw_mode_shake256),
.raw_msg_len(dp_raw_msg_len),
.raw_out_len(dp_raw_out_len),
.raw_dsc(dp_raw_dsc),
.raw_in_data(dp_raw_in_data),
.raw_in_valid(dp_raw_in_valid),
.raw_in_ready(dp_raw_in_ready),
.raw_out_data(dp_raw_out_data),
.raw_out_valid(dp_raw_out_valid),
.raw_out_ready(dp_raw_out_ready),
.raw_busy(dp_raw_busy),
.raw_done(dp_raw_done),
.raw_error(dp_raw_error),
.vec_start(dp_vec_start),
.vec_cmd(dp_vec_cmd),
.vec_profile(dp_vec_profile),
.vec_field_sel(dp_vec_field_sel),
.vec_length(dp_vec_length),
.vec_in_a(dp_vec_in_a),
.vec_in_b(dp_vec_in_b),
.vec_in_valid(dp_vec_in_valid),
.vec_in_ready(dp_vec_in_ready),
.vec_out_data(dp_vec_out_data),
.vec_out_index(dp_vec_out_index),
.vec_out_valid(dp_vec_out_valid),
.vec_out_ready(dp_vec_out_ready),
.vec_busy(dp_vec_busy),
.vec_done(dp_vec_done),
.vec_error(dp_vec_error),
.vec_v_loaded(dp_vec_v_loaded),
.vec_w_loaded(dp_vec_w_loaded)
);
