wire  k_d_rst_n;
wire [1:0] k_d_request_owner;
wire [1:0] k_d_resource_owner;
wire  k_d_locked;
wire [3:0] k_d_accepted_start;
wire [3:0] k_d_rejected_start;
wire  k_d_sample_start;
wire  k_d_sample_mode_shake256;
wire [15:0] k_d_sample_msg_len;
wire [15:0] k_d_sample_dsc;
wire [1:0] k_d_sample_field0;
wire  k_d_sample_nonzero0;
wire [15:0] k_d_sample_count0;
wire [15:0] k_d_sample_budget0;
wire [1:0] k_d_sample_field1;
wire  k_d_sample_nonzero1;
wire [15:0] k_d_sample_count1;
wire [15:0] k_d_sample_budget1;
wire [15:0] k_d_sample_tail_len;
wire [7:0] k_d_sample_in_data;
wire  k_d_sample_in_valid;
wire  k_d_sample_in_ready;
wire [8:0] k_d_sample_data;
wire  k_d_sample_valid;
wire  k_d_sample_ready;
wire  k_d_sample_segment;
wire [7:0] k_d_sample_tail_data;
wire  k_d_sample_tail_valid;
wire  k_d_sample_tail_ready;
wire  k_d_sample_busy;
wire  k_d_sample_done;
wire  k_d_sample_error;
wire  k_d_challenge_start;
wire  k_d_challenge_mode_shake256;
wire [15:0] k_d_challenge_msg_len;
wire [9:0] k_d_challenge_length_t;
wire [9:0] k_d_challenge_weight_w;
wire [15:0] k_d_challenge_byte_budget;
wire [7:0] k_d_challenge_in_data;
wire  k_d_challenge_in_valid;
wire  k_d_challenge_in_ready;
wire  k_d_challenge_out_bit;
wire [9:0] k_d_challenge_out_index;
wire  k_d_challenge_out_valid;
wire  k_d_challenge_out_ready;
wire  k_d_challenge_busy;
wire  k_d_challenge_done;
wire  k_d_challenge_error;
wire [1:0] k_d_tree_request_owner;
wire [1:0] k_d_tree_resource_owner;
wire  k_d_tree_locked;
wire  k_d_seed_start;
wire [4:0] k_d_seed_profile;
wire [7:0] k_d_seed_in_data;
wire  k_d_seed_in_valid;
wire  k_d_seed_in_ready;
wire [31:0] k_d_seed_out_data;
wire [9:0] k_d_seed_out_leaf;
wire [3:0] k_d_seed_out_word;
wire  k_d_seed_out_valid;
wire  k_d_seed_out_ready;
wire  k_d_seed_busy;
wire  k_d_seed_done;
wire  k_d_seed_error;
wire  k_d_merkle_start;
wire [4:0] k_d_merkle_profile;
wire [31:0] k_d_merkle_in_data;
wire  k_d_merkle_in_valid;
wire  k_d_merkle_in_ready;
wire [31:0] k_d_merkle_out_data;
wire [3:0] k_d_merkle_out_word;
wire  k_d_merkle_out_valid;
wire  k_d_merkle_out_ready;
wire  k_d_merkle_busy;
wire  k_d_merkle_done;
wire  k_d_merkle_error;
wire  k_d_disclosure_start;
wire [1:0] k_d_disclosure_op;
wire [4:0] k_d_disclosure_profile;
wire [511:0] k_d_disclosure_salt;
wire [15:0] k_d_disclosure_payload_words;
wire  k_d_disclosure_challenge_bit;
wire  k_d_disclosure_challenge_valid;
wire  k_d_disclosure_challenge_ready;
wire [31:0] k_d_disclosure_in_data;
wire  k_d_disclosure_in_valid;
wire  k_d_disclosure_in_ready;
wire [31:0] k_d_disclosure_out_data;
wire  k_d_disclosure_out_valid;
wire  k_d_disclosure_out_ready;
wire [10:0] k_d_disclosure_out_node;
wire [3:0] k_d_disclosure_out_word;
wire  k_d_disclosure_busy;
wire  k_d_disclosure_done;
wire  k_d_disclosure_error;
wire [10:0] k_d_disclosure_published_count;
wire  k_d_raw_start;
wire  k_d_raw_mode_shake256;
wire [15:0] k_d_raw_msg_len;
wire [15:0] k_d_raw_out_len;
wire [15:0] k_d_raw_dsc;
wire [7:0] k_d_raw_in_data;
wire  k_d_raw_in_valid;
wire  k_d_raw_in_ready;
wire [7:0] k_d_raw_out_data;
wire  k_d_raw_out_valid;
wire  k_d_raw_out_ready;
wire  k_d_raw_busy;
wire  k_d_raw_done;
wire  k_d_raw_error;
wire  k_d_vec_start;
wire [2:0] k_d_vec_cmd;
wire [4:0] k_d_vec_profile;
wire [1:0] k_d_vec_field_sel;
wire [7:0] k_d_vec_length;
wire [8:0] k_d_vec_in_a;
wire [8:0] k_d_vec_in_b;
wire  k_d_vec_in_valid;
wire  k_d_vec_in_ready;
wire [8:0] k_d_vec_out_data;
wire [7:0] k_d_vec_out_index;
wire  k_d_vec_out_valid;
wire  k_d_vec_out_ready;
wire  k_d_vec_busy;
wire  k_d_vec_done;
wire  k_d_vec_error;
wire  k_d_vec_v_loaded;
wire  k_d_vec_w_loaded;
wire  s_d_rst_n;
wire [1:0] s_d_request_owner;
wire [1:0] s_d_resource_owner;
wire  s_d_locked;
wire [3:0] s_d_accepted_start;
wire [3:0] s_d_rejected_start;
wire  s_d_sample_start;
wire  s_d_sample_mode_shake256;
wire [15:0] s_d_sample_msg_len;
wire [15:0] s_d_sample_dsc;
wire [1:0] s_d_sample_field0;
wire  s_d_sample_nonzero0;
wire [15:0] s_d_sample_count0;
wire [15:0] s_d_sample_budget0;
wire [1:0] s_d_sample_field1;
wire  s_d_sample_nonzero1;
wire [15:0] s_d_sample_count1;
wire [15:0] s_d_sample_budget1;
wire [15:0] s_d_sample_tail_len;
wire [7:0] s_d_sample_in_data;
wire  s_d_sample_in_valid;
wire  s_d_sample_in_ready;
wire [8:0] s_d_sample_data;
wire  s_d_sample_valid;
wire  s_d_sample_ready;
wire  s_d_sample_segment;
wire [7:0] s_d_sample_tail_data;
wire  s_d_sample_tail_valid;
wire  s_d_sample_tail_ready;
wire  s_d_sample_busy;
wire  s_d_sample_done;
wire  s_d_sample_error;
wire  s_d_challenge_start;
wire  s_d_challenge_mode_shake256;
wire [15:0] s_d_challenge_msg_len;
wire [9:0] s_d_challenge_length_t;
wire [9:0] s_d_challenge_weight_w;
wire [15:0] s_d_challenge_byte_budget;
wire [7:0] s_d_challenge_in_data;
wire  s_d_challenge_in_valid;
wire  s_d_challenge_in_ready;
wire  s_d_challenge_out_bit;
wire [9:0] s_d_challenge_out_index;
wire  s_d_challenge_out_valid;
wire  s_d_challenge_out_ready;
wire  s_d_challenge_busy;
wire  s_d_challenge_done;
wire  s_d_challenge_error;
wire [1:0] s_d_tree_request_owner;
wire [1:0] s_d_tree_resource_owner;
wire  s_d_tree_locked;
wire  s_d_seed_start;
wire [4:0] s_d_seed_profile;
wire [7:0] s_d_seed_in_data;
wire  s_d_seed_in_valid;
wire  s_d_seed_in_ready;
wire [31:0] s_d_seed_out_data;
wire [9:0] s_d_seed_out_leaf;
wire [3:0] s_d_seed_out_word;
wire  s_d_seed_out_valid;
wire  s_d_seed_out_ready;
wire  s_d_seed_busy;
wire  s_d_seed_done;
wire  s_d_seed_error;
wire  s_d_merkle_start;
wire [4:0] s_d_merkle_profile;
wire [31:0] s_d_merkle_in_data;
wire  s_d_merkle_in_valid;
wire  s_d_merkle_in_ready;
wire [31:0] s_d_merkle_out_data;
wire [3:0] s_d_merkle_out_word;
wire  s_d_merkle_out_valid;
wire  s_d_merkle_out_ready;
wire  s_d_merkle_busy;
wire  s_d_merkle_done;
wire  s_d_merkle_error;
wire  s_d_disclosure_start;
wire [1:0] s_d_disclosure_op;
wire [4:0] s_d_disclosure_profile;
wire [511:0] s_d_disclosure_salt;
wire [15:0] s_d_disclosure_payload_words;
wire  s_d_disclosure_challenge_bit;
wire  s_d_disclosure_challenge_valid;
wire  s_d_disclosure_challenge_ready;
wire [31:0] s_d_disclosure_in_data;
wire  s_d_disclosure_in_valid;
wire  s_d_disclosure_in_ready;
wire [31:0] s_d_disclosure_out_data;
wire  s_d_disclosure_out_valid;
wire  s_d_disclosure_out_ready;
wire [10:0] s_d_disclosure_out_node;
wire [3:0] s_d_disclosure_out_word;
wire  s_d_disclosure_busy;
wire  s_d_disclosure_done;
wire  s_d_disclosure_error;
wire [10:0] s_d_disclosure_published_count;
wire  s_d_raw_start;
wire  s_d_raw_mode_shake256;
wire [15:0] s_d_raw_msg_len;
wire [15:0] s_d_raw_out_len;
wire [15:0] s_d_raw_dsc;
wire [7:0] s_d_raw_in_data;
wire  s_d_raw_in_valid;
wire  s_d_raw_in_ready;
wire [7:0] s_d_raw_out_data;
wire  s_d_raw_out_valid;
wire  s_d_raw_out_ready;
wire  s_d_raw_busy;
wire  s_d_raw_done;
wire  s_d_raw_error;
wire  s_d_vec_start;
wire [2:0] s_d_vec_cmd;
wire [4:0] s_d_vec_profile;
wire [1:0] s_d_vec_field_sel;
wire [7:0] s_d_vec_length;
wire [8:0] s_d_vec_in_a;
wire [8:0] s_d_vec_in_b;
wire  s_d_vec_in_valid;
wire  s_d_vec_in_ready;
wire [8:0] s_d_vec_out_data;
wire [7:0] s_d_vec_out_index;
wire  s_d_vec_out_valid;
wire  s_d_vec_out_ready;
wire  s_d_vec_busy;
wire  s_d_vec_done;
wire  s_d_vec_error;
wire  s_d_vec_v_loaded;
wire  s_d_vec_w_loaded;
wire  s_c_rst_n;
wire  s_c_start;
wire  s_c_mode_shake256;
wire [17:0] s_c_msg_len;
wire [15:0] s_c_out_len;
wire [15:0] s_c_dsc;
wire [7:0] s_c_in_data;
wire  s_c_in_valid;
wire  s_c_in_ready;
wire [7:0] s_c_out_data;
wire  s_c_out_valid;
wire  s_c_out_ready;
wire  s_c_busy;
wire  s_c_done;
wire  s_c_error;
wire  s_c_active;
wire  f_x_rst_n;
wire  f_x_start;
wire  f_x_mode_shake256;
wire [17:0] f_x_msg_len;
wire [15:0] f_x_out_len;
wire [15:0] f_x_dsc;
wire [7:0] f_x_in_data;
wire  f_x_in_valid;
wire  f_x_in_ready;
wire [7:0] f_x_out_data;
wire  f_x_out_valid;
wire  f_x_out_ready;
wire  f_x_busy;
wire  f_x_done;
wire  f_x_error;
wire  f_m_rst_n;
wire  f_m_wr_valid;
wire  f_m_wr_ready;
wire  f_m_wr_bank;
wire [10:0] f_m_wr_node;
wire [3:0] f_m_wr_word;
wire [31:0] f_m_wr_data;
wire  f_m_wr_error;
wire  f_m_rd_valid;
wire  f_m_rd_ready;
wire  f_m_rd_bank;
wire [10:0] f_m_rd_node;
wire [3:0] f_m_rd_word;
wire  f_m_rsp_valid;
wire  f_m_rsp_ready;
wire [31:0] f_m_rsp_data;
wire  f_m_rsp_error;
wire  f_v_rst_n;
wire  f_v_start;
wire [2:0] f_v_cmd;
wire [4:0] f_v_profile;
wire [1:0] f_v_field_sel;
wire [7:0] f_v_length;
wire [8:0] f_v_in_a;
wire [8:0] f_v_in_b;
wire  f_v_in_valid;
wire  f_v_in_ready;
wire [8:0] f_v_out_data;
wire [7:0] f_v_out_index;
wire  f_v_out_valid;
wire  f_v_out_ready;
wire  f_v_busy;
wire  f_v_done;
wire  f_v_error;
wire  f_v_v_loaded;
wire  f_v_w_loaded;
wire  d_m_rst_n;
wire  d_m_wr_valid;
wire  d_m_wr_ready;
wire  d_m_wr_bank;
wire [10:0] d_m_wr_node;
wire [3:0] d_m_wr_word;
wire [31:0] d_m_wr_data;
wire  d_m_wr_error;
wire  d_m_rd_valid;
wire  d_m_rd_ready;
wire  d_m_rd_bank;
wire [10:0] d_m_rd_node;
wire [3:0] d_m_rd_word;
wire  d_m_rsp_valid;
wire  d_m_rsp_ready;
wire [31:0] d_m_rsp_data;
wire  d_m_rsp_error;
wire  d_x_rst_n;
wire  d_x_start;
wire  d_x_mode_shake256;
wire [17:0] d_x_msg_len;
wire [15:0] d_x_out_len;
wire [15:0] d_x_dsc;
wire [7:0] d_x_in_data;
wire  d_x_in_valid;
wire  d_x_in_ready;
wire [7:0] d_x_out_data;
wire  d_x_out_valid;
wire  d_x_out_ready;
wire  d_x_busy;
wire  d_x_done;
wire  d_x_error;
wire  d_v_rst_n;
wire  d_v_start;
wire [2:0] d_v_cmd;
wire [4:0] d_v_profile;
wire [1:0] d_v_field_sel;
wire [7:0] d_v_length;
wire [8:0] d_v_in_a;
wire [8:0] d_v_in_b;
wire  d_v_in_valid;
wire  d_v_in_ready;
wire [8:0] d_v_out_data;
wire [7:0] d_v_out_index;
wire  d_v_out_valid;
wire  d_v_out_ready;
wire  d_v_busy;
wire  d_v_done;
wire  d_v_error;
wire  d_v_v_loaded;
wire  d_v_w_loaded;
wire  p_d_rst_n;
assign p_d_rst_n=client_rst_n && ((kg) ? k_d_rst_n : (sg) ? s_d_rst_n : client_rst_n);
wire [1:0] p_d_request_owner;
assign p_d_request_owner=(kg) ? k_d_request_owner : (sg) ? s_d_request_owner : 0;
wire [1:0] p_d_resource_owner;
assign k_d_resource_owner=(kg) ? p_d_resource_owner : 0;
assign s_d_resource_owner=(sg) ? p_d_resource_owner : 0;
wire  p_d_locked;
assign k_d_locked=(kg) ? p_d_locked : 0;
assign s_d_locked=(sg) ? p_d_locked : 0;
wire [3:0] p_d_accepted_start;
assign k_d_accepted_start=(kg) ? p_d_accepted_start : 0;
assign s_d_accepted_start=(sg) ? p_d_accepted_start : 0;
wire [3:0] p_d_rejected_start;
assign k_d_rejected_start=(kg) ? p_d_rejected_start : 0;
assign s_d_rejected_start=(sg) ? p_d_rejected_start : 0;
wire  p_d_sample_start;
assign p_d_sample_start=(kg) ? k_d_sample_start : (sg) ? s_d_sample_start : 0;
wire  p_d_sample_mode_shake256;
assign p_d_sample_mode_shake256=(kg) ? k_d_sample_mode_shake256 : (sg) ? s_d_sample_mode_shake256 : 0;
wire [15:0] p_d_sample_msg_len;
assign p_d_sample_msg_len=(kg) ? k_d_sample_msg_len : (sg) ? s_d_sample_msg_len : 0;
wire [15:0] p_d_sample_dsc;
assign p_d_sample_dsc=(kg) ? k_d_sample_dsc : (sg) ? s_d_sample_dsc : 0;
wire [1:0] p_d_sample_field0;
assign p_d_sample_field0=(kg) ? k_d_sample_field0 : (sg) ? s_d_sample_field0 : 0;
wire  p_d_sample_nonzero0;
assign p_d_sample_nonzero0=(kg) ? k_d_sample_nonzero0 : (sg) ? s_d_sample_nonzero0 : 0;
wire [15:0] p_d_sample_count0;
assign p_d_sample_count0=(kg) ? k_d_sample_count0 : (sg) ? s_d_sample_count0 : 0;
wire [15:0] p_d_sample_budget0;
assign p_d_sample_budget0=(kg) ? k_d_sample_budget0 : (sg) ? s_d_sample_budget0 : 0;
wire [1:0] p_d_sample_field1;
assign p_d_sample_field1=(kg) ? k_d_sample_field1 : (sg) ? s_d_sample_field1 : 0;
wire  p_d_sample_nonzero1;
assign p_d_sample_nonzero1=(kg) ? k_d_sample_nonzero1 : (sg) ? s_d_sample_nonzero1 : 0;
wire [15:0] p_d_sample_count1;
assign p_d_sample_count1=(kg) ? k_d_sample_count1 : (sg) ? s_d_sample_count1 : 0;
wire [15:0] p_d_sample_budget1;
assign p_d_sample_budget1=(kg) ? k_d_sample_budget1 : (sg) ? s_d_sample_budget1 : 0;
wire [15:0] p_d_sample_tail_len;
assign p_d_sample_tail_len=(kg) ? k_d_sample_tail_len : (sg) ? s_d_sample_tail_len : 0;
wire [7:0] p_d_sample_in_data;
assign p_d_sample_in_data=(kg) ? k_d_sample_in_data : (sg) ? s_d_sample_in_data : 0;
wire  p_d_sample_in_valid;
assign p_d_sample_in_valid=(kg) ? k_d_sample_in_valid : (sg) ? s_d_sample_in_valid : 0;
wire  p_d_sample_in_ready;
assign k_d_sample_in_ready=(kg) ? p_d_sample_in_ready : 0;
assign s_d_sample_in_ready=(sg) ? p_d_sample_in_ready : 0;
wire [8:0] p_d_sample_data;
assign k_d_sample_data=(kg) ? p_d_sample_data : 0;
assign s_d_sample_data=(sg) ? p_d_sample_data : 0;
wire  p_d_sample_valid;
assign k_d_sample_valid=(kg) ? p_d_sample_valid : 0;
assign s_d_sample_valid=(sg) ? p_d_sample_valid : 0;
wire  p_d_sample_ready;
assign p_d_sample_ready=(kg) ? k_d_sample_ready : (sg) ? s_d_sample_ready : 0;
wire  p_d_sample_segment;
assign k_d_sample_segment=(kg) ? p_d_sample_segment : 0;
assign s_d_sample_segment=(sg) ? p_d_sample_segment : 0;
wire [7:0] p_d_sample_tail_data;
assign k_d_sample_tail_data=(kg) ? p_d_sample_tail_data : 0;
assign s_d_sample_tail_data=(sg) ? p_d_sample_tail_data : 0;
wire  p_d_sample_tail_valid;
assign k_d_sample_tail_valid=(kg) ? p_d_sample_tail_valid : 0;
assign s_d_sample_tail_valid=(sg) ? p_d_sample_tail_valid : 0;
wire  p_d_sample_tail_ready;
assign p_d_sample_tail_ready=(kg) ? k_d_sample_tail_ready : (sg) ? s_d_sample_tail_ready : 0;
wire  p_d_sample_busy;
assign k_d_sample_busy=(kg) ? p_d_sample_busy : 0;
assign s_d_sample_busy=(sg) ? p_d_sample_busy : 0;
wire  p_d_sample_done;
assign k_d_sample_done=(kg) ? p_d_sample_done : 0;
assign s_d_sample_done=(sg) ? p_d_sample_done : 0;
wire  p_d_sample_error;
assign k_d_sample_error=(kg) ? p_d_sample_error : 0;
assign s_d_sample_error=(sg) ? p_d_sample_error : 0;
wire  p_d_challenge_start;
assign p_d_challenge_start=(kg) ? k_d_challenge_start : (sg) ? s_d_challenge_start : 0;
wire  p_d_challenge_mode_shake256;
assign p_d_challenge_mode_shake256=(kg) ? k_d_challenge_mode_shake256 : (sg) ? s_d_challenge_mode_shake256 : 0;
wire [15:0] p_d_challenge_msg_len;
assign p_d_challenge_msg_len=(kg) ? k_d_challenge_msg_len : (sg) ? s_d_challenge_msg_len : 0;
wire [9:0] p_d_challenge_length_t;
assign p_d_challenge_length_t=(kg) ? k_d_challenge_length_t : (sg) ? s_d_challenge_length_t : 0;
wire [9:0] p_d_challenge_weight_w;
assign p_d_challenge_weight_w=(kg) ? k_d_challenge_weight_w : (sg) ? s_d_challenge_weight_w : 0;
wire [15:0] p_d_challenge_byte_budget;
assign p_d_challenge_byte_budget=(kg) ? k_d_challenge_byte_budget : (sg) ? s_d_challenge_byte_budget : 0;
wire [7:0] p_d_challenge_in_data;
assign p_d_challenge_in_data=(kg) ? k_d_challenge_in_data : (sg) ? s_d_challenge_in_data : 0;
wire  p_d_challenge_in_valid;
assign p_d_challenge_in_valid=(kg) ? k_d_challenge_in_valid : (sg) ? s_d_challenge_in_valid : 0;
wire  p_d_challenge_in_ready;
assign k_d_challenge_in_ready=(kg) ? p_d_challenge_in_ready : 0;
assign s_d_challenge_in_ready=(sg) ? p_d_challenge_in_ready : 0;
wire  p_d_challenge_out_bit;
assign k_d_challenge_out_bit=(kg) ? p_d_challenge_out_bit : 0;
assign s_d_challenge_out_bit=(sg) ? p_d_challenge_out_bit : 0;
wire [9:0] p_d_challenge_out_index;
assign k_d_challenge_out_index=(kg) ? p_d_challenge_out_index : 0;
assign s_d_challenge_out_index=(sg) ? p_d_challenge_out_index : 0;
wire  p_d_challenge_out_valid;
assign k_d_challenge_out_valid=(kg) ? p_d_challenge_out_valid : 0;
assign s_d_challenge_out_valid=(sg) ? p_d_challenge_out_valid : 0;
wire  p_d_challenge_out_ready;
assign p_d_challenge_out_ready=(kg) ? k_d_challenge_out_ready : (sg) ? s_d_challenge_out_ready : 0;
wire  p_d_challenge_busy;
assign k_d_challenge_busy=(kg) ? p_d_challenge_busy : 0;
assign s_d_challenge_busy=(sg) ? p_d_challenge_busy : 0;
wire  p_d_challenge_done;
assign k_d_challenge_done=(kg) ? p_d_challenge_done : 0;
assign s_d_challenge_done=(sg) ? p_d_challenge_done : 0;
wire  p_d_challenge_error;
assign k_d_challenge_error=(kg) ? p_d_challenge_error : 0;
assign s_d_challenge_error=(sg) ? p_d_challenge_error : 0;
wire [1:0] p_d_tree_request_owner;
assign p_d_tree_request_owner=(kg) ? k_d_tree_request_owner : (sg) ? s_d_tree_request_owner : 0;
wire [1:0] p_d_tree_resource_owner;
assign k_d_tree_resource_owner=(kg) ? p_d_tree_resource_owner : 0;
assign s_d_tree_resource_owner=(sg) ? p_d_tree_resource_owner : 0;
wire  p_d_tree_locked;
assign k_d_tree_locked=(kg) ? p_d_tree_locked : 0;
assign s_d_tree_locked=(sg) ? p_d_tree_locked : 0;
wire  p_d_seed_start;
assign p_d_seed_start=(kg) ? k_d_seed_start : (sg) ? s_d_seed_start : 0;
wire [4:0] p_d_seed_profile;
assign p_d_seed_profile=(kg) ? k_d_seed_profile : (sg) ? s_d_seed_profile : 0;
wire [7:0] p_d_seed_in_data;
assign p_d_seed_in_data=(kg) ? k_d_seed_in_data : (sg) ? s_d_seed_in_data : 0;
wire  p_d_seed_in_valid;
assign p_d_seed_in_valid=(kg) ? k_d_seed_in_valid : (sg) ? s_d_seed_in_valid : 0;
wire  p_d_seed_in_ready;
assign k_d_seed_in_ready=(kg) ? p_d_seed_in_ready : 0;
assign s_d_seed_in_ready=(sg) ? p_d_seed_in_ready : 0;
wire [31:0] p_d_seed_out_data;
assign k_d_seed_out_data=(kg) ? p_d_seed_out_data : 0;
assign s_d_seed_out_data=(sg) ? p_d_seed_out_data : 0;
wire [9:0] p_d_seed_out_leaf;
assign k_d_seed_out_leaf=(kg) ? p_d_seed_out_leaf : 0;
assign s_d_seed_out_leaf=(sg) ? p_d_seed_out_leaf : 0;
wire [3:0] p_d_seed_out_word;
assign k_d_seed_out_word=(kg) ? p_d_seed_out_word : 0;
assign s_d_seed_out_word=(sg) ? p_d_seed_out_word : 0;
wire  p_d_seed_out_valid;
assign k_d_seed_out_valid=(kg) ? p_d_seed_out_valid : 0;
assign s_d_seed_out_valid=(sg) ? p_d_seed_out_valid : 0;
wire  p_d_seed_out_ready;
assign p_d_seed_out_ready=(kg) ? k_d_seed_out_ready : (sg) ? s_d_seed_out_ready : 0;
wire  p_d_seed_busy;
assign k_d_seed_busy=(kg) ? p_d_seed_busy : 0;
assign s_d_seed_busy=(sg) ? p_d_seed_busy : 0;
wire  p_d_seed_done;
assign k_d_seed_done=(kg) ? p_d_seed_done : 0;
assign s_d_seed_done=(sg) ? p_d_seed_done : 0;
wire  p_d_seed_error;
assign k_d_seed_error=(kg) ? p_d_seed_error : 0;
assign s_d_seed_error=(sg) ? p_d_seed_error : 0;
wire  p_d_merkle_start;
assign p_d_merkle_start=(kg) ? k_d_merkle_start : (sg) ? s_d_merkle_start : 0;
wire [4:0] p_d_merkle_profile;
assign p_d_merkle_profile=(kg) ? k_d_merkle_profile : (sg) ? s_d_merkle_profile : 0;
wire [31:0] p_d_merkle_in_data;
assign p_d_merkle_in_data=(kg) ? k_d_merkle_in_data : (sg) ? s_d_merkle_in_data : 0;
wire  p_d_merkle_in_valid;
assign p_d_merkle_in_valid=(kg) ? k_d_merkle_in_valid : (sg) ? s_d_merkle_in_valid : 0;
wire  p_d_merkle_in_ready;
assign k_d_merkle_in_ready=(kg) ? p_d_merkle_in_ready : 0;
assign s_d_merkle_in_ready=(sg) ? p_d_merkle_in_ready : 0;
wire [31:0] p_d_merkle_out_data;
assign k_d_merkle_out_data=(kg) ? p_d_merkle_out_data : 0;
assign s_d_merkle_out_data=(sg) ? p_d_merkle_out_data : 0;
wire [3:0] p_d_merkle_out_word;
assign k_d_merkle_out_word=(kg) ? p_d_merkle_out_word : 0;
assign s_d_merkle_out_word=(sg) ? p_d_merkle_out_word : 0;
wire  p_d_merkle_out_valid;
assign k_d_merkle_out_valid=(kg) ? p_d_merkle_out_valid : 0;
assign s_d_merkle_out_valid=(sg) ? p_d_merkle_out_valid : 0;
wire  p_d_merkle_out_ready;
assign p_d_merkle_out_ready=(kg) ? k_d_merkle_out_ready : (sg) ? s_d_merkle_out_ready : 0;
wire  p_d_merkle_busy;
assign k_d_merkle_busy=(kg) ? p_d_merkle_busy : 0;
assign s_d_merkle_busy=(sg) ? p_d_merkle_busy : 0;
wire  p_d_merkle_done;
assign k_d_merkle_done=(kg) ? p_d_merkle_done : 0;
assign s_d_merkle_done=(sg) ? p_d_merkle_done : 0;
wire  p_d_merkle_error;
assign k_d_merkle_error=(kg) ? p_d_merkle_error : 0;
assign s_d_merkle_error=(sg) ? p_d_merkle_error : 0;
wire  p_d_disclosure_start;
assign p_d_disclosure_start=(kg) ? k_d_disclosure_start : (sg) ? s_d_disclosure_start : 0;
wire [1:0] p_d_disclosure_op;
assign p_d_disclosure_op=(kg) ? k_d_disclosure_op : (sg) ? s_d_disclosure_op : 0;
wire [4:0] p_d_disclosure_profile;
assign p_d_disclosure_profile=(kg) ? k_d_disclosure_profile : (sg) ? s_d_disclosure_profile : 0;
wire [511:0] p_d_disclosure_salt;
assign p_d_disclosure_salt=(kg) ? k_d_disclosure_salt : (sg) ? s_d_disclosure_salt : 0;
wire [15:0] p_d_disclosure_payload_words;
assign p_d_disclosure_payload_words=(kg) ? k_d_disclosure_payload_words : (sg) ? s_d_disclosure_payload_words : 0;
wire  p_d_disclosure_challenge_bit;
assign p_d_disclosure_challenge_bit=(kg) ? k_d_disclosure_challenge_bit : (sg) ? s_d_disclosure_challenge_bit : 0;
wire  p_d_disclosure_challenge_valid;
assign p_d_disclosure_challenge_valid=(kg) ? k_d_disclosure_challenge_valid : (sg) ? s_d_disclosure_challenge_valid : 0;
wire  p_d_disclosure_challenge_ready;
assign k_d_disclosure_challenge_ready=(kg) ? p_d_disclosure_challenge_ready : 0;
assign s_d_disclosure_challenge_ready=(sg) ? p_d_disclosure_challenge_ready : 0;
wire [31:0] p_d_disclosure_in_data;
assign p_d_disclosure_in_data=(kg) ? k_d_disclosure_in_data : (sg) ? s_d_disclosure_in_data : 0;
wire  p_d_disclosure_in_valid;
assign p_d_disclosure_in_valid=(kg) ? k_d_disclosure_in_valid : (sg) ? s_d_disclosure_in_valid : 0;
wire  p_d_disclosure_in_ready;
assign k_d_disclosure_in_ready=(kg) ? p_d_disclosure_in_ready : 0;
assign s_d_disclosure_in_ready=(sg) ? p_d_disclosure_in_ready : 0;
wire [31:0] p_d_disclosure_out_data;
assign k_d_disclosure_out_data=(kg) ? p_d_disclosure_out_data : 0;
assign s_d_disclosure_out_data=(sg) ? p_d_disclosure_out_data : 0;
wire  p_d_disclosure_out_valid;
assign k_d_disclosure_out_valid=(kg) ? p_d_disclosure_out_valid : 0;
assign s_d_disclosure_out_valid=(sg) ? p_d_disclosure_out_valid : 0;
wire  p_d_disclosure_out_ready;
assign p_d_disclosure_out_ready=(kg) ? k_d_disclosure_out_ready : (sg) ? s_d_disclosure_out_ready : 0;
wire [10:0] p_d_disclosure_out_node;
assign k_d_disclosure_out_node=(kg) ? p_d_disclosure_out_node : 0;
assign s_d_disclosure_out_node=(sg) ? p_d_disclosure_out_node : 0;
wire [3:0] p_d_disclosure_out_word;
assign k_d_disclosure_out_word=(kg) ? p_d_disclosure_out_word : 0;
assign s_d_disclosure_out_word=(sg) ? p_d_disclosure_out_word : 0;
wire  p_d_disclosure_busy;
assign k_d_disclosure_busy=(kg) ? p_d_disclosure_busy : 0;
assign s_d_disclosure_busy=(sg) ? p_d_disclosure_busy : 0;
wire  p_d_disclosure_done;
assign k_d_disclosure_done=(kg) ? p_d_disclosure_done : 0;
assign s_d_disclosure_done=(sg) ? p_d_disclosure_done : 0;
wire  p_d_disclosure_error;
assign k_d_disclosure_error=(kg) ? p_d_disclosure_error : 0;
assign s_d_disclosure_error=(sg) ? p_d_disclosure_error : 0;
wire [10:0] p_d_disclosure_published_count;
assign k_d_disclosure_published_count=(kg) ? p_d_disclosure_published_count : 0;
assign s_d_disclosure_published_count=(sg) ? p_d_disclosure_published_count : 0;
wire  p_d_raw_start;
assign p_d_raw_start=(kg) ? k_d_raw_start : (sg) ? s_d_raw_start : 0;
wire  p_d_raw_mode_shake256;
assign p_d_raw_mode_shake256=(kg) ? k_d_raw_mode_shake256 : (sg) ? s_d_raw_mode_shake256 : 0;
wire [15:0] p_d_raw_msg_len;
assign p_d_raw_msg_len=(kg) ? k_d_raw_msg_len : (sg) ? s_d_raw_msg_len : 0;
wire [15:0] p_d_raw_out_len;
assign p_d_raw_out_len=(kg) ? k_d_raw_out_len : (sg) ? s_d_raw_out_len : 0;
wire [15:0] p_d_raw_dsc;
assign p_d_raw_dsc=(kg) ? k_d_raw_dsc : (sg) ? s_d_raw_dsc : 0;
wire [7:0] p_d_raw_in_data;
assign p_d_raw_in_data=(kg) ? k_d_raw_in_data : (sg) ? s_d_raw_in_data : 0;
wire  p_d_raw_in_valid;
assign p_d_raw_in_valid=(kg) ? k_d_raw_in_valid : (sg) ? s_d_raw_in_valid : 0;
wire  p_d_raw_in_ready;
assign k_d_raw_in_ready=(kg) ? p_d_raw_in_ready : 0;
assign s_d_raw_in_ready=(sg) ? p_d_raw_in_ready : 0;
wire [7:0] p_d_raw_out_data;
assign k_d_raw_out_data=(kg) ? p_d_raw_out_data : 0;
assign s_d_raw_out_data=(sg) ? p_d_raw_out_data : 0;
wire  p_d_raw_out_valid;
assign k_d_raw_out_valid=(kg) ? p_d_raw_out_valid : 0;
assign s_d_raw_out_valid=(sg) ? p_d_raw_out_valid : 0;
wire  p_d_raw_out_ready;
assign p_d_raw_out_ready=(kg) ? k_d_raw_out_ready : (sg) ? s_d_raw_out_ready : 0;
wire  p_d_raw_busy;
assign k_d_raw_busy=(kg) ? p_d_raw_busy : 0;
assign s_d_raw_busy=(sg) ? p_d_raw_busy : 0;
wire  p_d_raw_done;
assign k_d_raw_done=(kg) ? p_d_raw_done : 0;
assign s_d_raw_done=(sg) ? p_d_raw_done : 0;
wire  p_d_raw_error;
assign k_d_raw_error=(kg) ? p_d_raw_error : 0;
assign s_d_raw_error=(sg) ? p_d_raw_error : 0;
wire  p_d_vec_start;
assign p_d_vec_start=(kg) ? k_d_vec_start : (sg) ? s_d_vec_start : 0;
wire [2:0] p_d_vec_cmd;
assign p_d_vec_cmd=(kg) ? k_d_vec_cmd : (sg) ? s_d_vec_cmd : 0;
wire [4:0] p_d_vec_profile;
assign p_d_vec_profile=(kg) ? k_d_vec_profile : (sg) ? s_d_vec_profile : 0;
wire [1:0] p_d_vec_field_sel;
assign p_d_vec_field_sel=(kg) ? k_d_vec_field_sel : (sg) ? s_d_vec_field_sel : 0;
wire [7:0] p_d_vec_length;
assign p_d_vec_length=(kg) ? k_d_vec_length : (sg) ? s_d_vec_length : 0;
wire [8:0] p_d_vec_in_a;
assign p_d_vec_in_a=(kg) ? k_d_vec_in_a : (sg) ? s_d_vec_in_a : 0;
wire [8:0] p_d_vec_in_b;
assign p_d_vec_in_b=(kg) ? k_d_vec_in_b : (sg) ? s_d_vec_in_b : 0;
wire  p_d_vec_in_valid;
assign p_d_vec_in_valid=(kg) ? k_d_vec_in_valid : (sg) ? s_d_vec_in_valid : 0;
wire  p_d_vec_in_ready;
assign k_d_vec_in_ready=(kg) ? p_d_vec_in_ready : 0;
assign s_d_vec_in_ready=(sg) ? p_d_vec_in_ready : 0;
wire [8:0] p_d_vec_out_data;
assign k_d_vec_out_data=(kg) ? p_d_vec_out_data : 0;
assign s_d_vec_out_data=(sg) ? p_d_vec_out_data : 0;
wire [7:0] p_d_vec_out_index;
assign k_d_vec_out_index=(kg) ? p_d_vec_out_index : 0;
assign s_d_vec_out_index=(sg) ? p_d_vec_out_index : 0;
wire  p_d_vec_out_valid;
assign k_d_vec_out_valid=(kg) ? p_d_vec_out_valid : 0;
assign s_d_vec_out_valid=(sg) ? p_d_vec_out_valid : 0;
wire  p_d_vec_out_ready;
assign p_d_vec_out_ready=(kg) ? k_d_vec_out_ready : (sg) ? s_d_vec_out_ready : 0;
wire  p_d_vec_busy;
assign k_d_vec_busy=(kg) ? p_d_vec_busy : 0;
assign s_d_vec_busy=(sg) ? p_d_vec_busy : 0;
wire  p_d_vec_done;
assign k_d_vec_done=(kg) ? p_d_vec_done : 0;
assign s_d_vec_done=(sg) ? p_d_vec_done : 0;
wire  p_d_vec_error;
assign k_d_vec_error=(kg) ? p_d_vec_error : 0;
assign s_d_vec_error=(sg) ? p_d_vec_error : 0;
wire  p_d_vec_v_loaded;
assign k_d_vec_v_loaded=(kg) ? p_d_vec_v_loaded : 0;
assign s_d_vec_v_loaded=(sg) ? p_d_vec_v_loaded : 0;
wire  p_d_vec_w_loaded;
assign k_d_vec_w_loaded=(kg) ? p_d_vec_w_loaded : 0;
assign s_d_vec_w_loaded=(sg) ? p_d_vec_w_loaded : 0;
wire  p_x_rst_n;
assign p_x_rst_n=client_rst_n && ((sg&&s_c_active) ? s_c_rst_n : (kg||(sg&&!s_c_active)) ? d_x_rst_n : (vf) ? f_x_rst_n : client_rst_n);
wire  p_x_start;
assign p_x_start=(sg&&s_c_active) ? s_c_start : (kg||(sg&&!s_c_active)) ? d_x_start : (vf) ? f_x_start : 0;
wire  p_x_mode_shake256;
assign p_x_mode_shake256=(sg&&s_c_active) ? s_c_mode_shake256 : (kg||(sg&&!s_c_active)) ? d_x_mode_shake256 : (vf) ? f_x_mode_shake256 : 0;
wire [17:0] p_x_msg_len;
assign p_x_msg_len=(sg&&s_c_active) ? s_c_msg_len : (kg||(sg&&!s_c_active)) ? d_x_msg_len : (vf) ? f_x_msg_len : 0;
wire [15:0] p_x_out_len;
assign p_x_out_len=(sg&&s_c_active) ? s_c_out_len : (kg||(sg&&!s_c_active)) ? d_x_out_len : (vf) ? f_x_out_len : 0;
wire [15:0] p_x_dsc;
assign p_x_dsc=(sg&&s_c_active) ? s_c_dsc : (kg||(sg&&!s_c_active)) ? d_x_dsc : (vf) ? f_x_dsc : 0;
wire [7:0] p_x_in_data;
assign p_x_in_data=(sg&&s_c_active) ? s_c_in_data : (kg||(sg&&!s_c_active)) ? d_x_in_data : (vf) ? f_x_in_data : 0;
wire  p_x_in_valid;
assign p_x_in_valid=(sg&&s_c_active) ? s_c_in_valid : (kg||(sg&&!s_c_active)) ? d_x_in_valid : (vf) ? f_x_in_valid : 0;
wire  p_x_in_ready;
assign s_c_in_ready=(sg&&s_c_active) ? p_x_in_ready : 0;
assign d_x_in_ready=(kg||(sg&&!s_c_active)) ? p_x_in_ready : 0;
assign f_x_in_ready=(vf) ? p_x_in_ready : 0;
wire [7:0] p_x_out_data;
assign s_c_out_data=(sg&&s_c_active) ? p_x_out_data : 0;
assign d_x_out_data=(kg||(sg&&!s_c_active)) ? p_x_out_data : 0;
assign f_x_out_data=(vf) ? p_x_out_data : 0;
wire  p_x_out_valid;
assign s_c_out_valid=(sg&&s_c_active) ? p_x_out_valid : 0;
assign d_x_out_valid=(kg||(sg&&!s_c_active)) ? p_x_out_valid : 0;
assign f_x_out_valid=(vf) ? p_x_out_valid : 0;
wire  p_x_out_ready;
assign p_x_out_ready=(sg&&s_c_active) ? s_c_out_ready : (kg||(sg&&!s_c_active)) ? d_x_out_ready : (vf) ? f_x_out_ready : 0;
wire  p_x_busy;
assign s_c_busy=(sg&&s_c_active) ? p_x_busy : 0;
assign d_x_busy=(kg||(sg&&!s_c_active)) ? p_x_busy : 0;
assign f_x_busy=(vf) ? p_x_busy : 0;
wire  p_x_done;
assign s_c_done=(sg&&s_c_active) ? p_x_done : 0;
assign d_x_done=(kg||(sg&&!s_c_active)) ? p_x_done : 0;
assign f_x_done=(vf) ? p_x_done : 0;
wire  p_x_error;
assign s_c_error=(sg&&s_c_active) ? p_x_error : 0;
assign d_x_error=(kg||(sg&&!s_c_active)) ? p_x_error : 0;
assign f_x_error=(vf) ? p_x_error : 0;
wire  p_m_rst_n;
assign p_m_rst_n=client_rst_n && ((kg||sg) ? d_m_rst_n : (vf) ? f_m_rst_n : client_rst_n);
wire  p_m_wr_valid;
assign p_m_wr_valid=(kg||sg) ? d_m_wr_valid : (vf) ? f_m_wr_valid : 0;
wire  p_m_wr_ready;
assign d_m_wr_ready=(kg||sg) ? p_m_wr_ready : 0;
assign f_m_wr_ready=(vf) ? p_m_wr_ready : 0;
wire  p_m_wr_bank;
assign p_m_wr_bank=(kg||sg) ? d_m_wr_bank : (vf) ? f_m_wr_bank : 0;
wire [10:0] p_m_wr_node;
assign p_m_wr_node=(kg||sg) ? d_m_wr_node : (vf) ? f_m_wr_node : 0;
wire [3:0] p_m_wr_word;
assign p_m_wr_word=(kg||sg) ? d_m_wr_word : (vf) ? f_m_wr_word : 0;
wire [31:0] p_m_wr_data;
assign p_m_wr_data=(kg||sg) ? d_m_wr_data : (vf) ? f_m_wr_data : 0;
wire  p_m_wr_error;
assign d_m_wr_error=(kg||sg) ? p_m_wr_error : 0;
assign f_m_wr_error=(vf) ? p_m_wr_error : 0;
wire  p_m_rd_valid;
assign p_m_rd_valid=(kg||sg) ? d_m_rd_valid : (vf) ? f_m_rd_valid : 0;
wire  p_m_rd_ready;
assign d_m_rd_ready=(kg||sg) ? p_m_rd_ready : 0;
assign f_m_rd_ready=(vf) ? p_m_rd_ready : 0;
wire  p_m_rd_bank;
assign p_m_rd_bank=(kg||sg) ? d_m_rd_bank : (vf) ? f_m_rd_bank : 0;
wire [10:0] p_m_rd_node;
assign p_m_rd_node=(kg||sg) ? d_m_rd_node : (vf) ? f_m_rd_node : 0;
wire [3:0] p_m_rd_word;
assign p_m_rd_word=(kg||sg) ? d_m_rd_word : (vf) ? f_m_rd_word : 0;
wire  p_m_rsp_valid;
assign d_m_rsp_valid=(kg||sg) ? p_m_rsp_valid : 0;
assign f_m_rsp_valid=(vf) ? p_m_rsp_valid : 0;
wire  p_m_rsp_ready;
assign p_m_rsp_ready=(kg||sg) ? d_m_rsp_ready : (vf) ? f_m_rsp_ready : 0;
wire [31:0] p_m_rsp_data;
assign d_m_rsp_data=(kg||sg) ? p_m_rsp_data : 0;
assign f_m_rsp_data=(vf) ? p_m_rsp_data : 0;
wire  p_m_rsp_error;
assign d_m_rsp_error=(kg||sg) ? p_m_rsp_error : 0;
assign f_m_rsp_error=(vf) ? p_m_rsp_error : 0;
wire  p_v_rst_n;
assign p_v_rst_n=client_rst_n && ((kg||sg) ? d_v_rst_n : (vf) ? f_v_rst_n : client_rst_n);
wire  p_v_start;
assign p_v_start=(kg||sg) ? d_v_start : (vf) ? f_v_start : 0;
wire [2:0] p_v_cmd;
assign p_v_cmd=(kg||sg) ? d_v_cmd : (vf) ? f_v_cmd : 0;
wire [4:0] p_v_profile;
assign p_v_profile=(kg||sg) ? d_v_profile : (vf) ? f_v_profile : 0;
wire [1:0] p_v_field_sel;
assign p_v_field_sel=(kg||sg) ? d_v_field_sel : (vf) ? f_v_field_sel : 0;
wire [7:0] p_v_length;
assign p_v_length=(kg||sg) ? d_v_length : (vf) ? f_v_length : 0;
wire [8:0] p_v_in_a;
assign p_v_in_a=(kg||sg) ? d_v_in_a : (vf) ? f_v_in_a : 0;
wire [8:0] p_v_in_b;
assign p_v_in_b=(kg||sg) ? d_v_in_b : (vf) ? f_v_in_b : 0;
wire  p_v_in_valid;
assign p_v_in_valid=(kg||sg) ? d_v_in_valid : (vf) ? f_v_in_valid : 0;
wire  p_v_in_ready;
assign d_v_in_ready=(kg||sg) ? p_v_in_ready : 0;
assign f_v_in_ready=(vf) ? p_v_in_ready : 0;
wire [8:0] p_v_out_data;
assign d_v_out_data=(kg||sg) ? p_v_out_data : 0;
assign f_v_out_data=(vf) ? p_v_out_data : 0;
wire [7:0] p_v_out_index;
assign d_v_out_index=(kg||sg) ? p_v_out_index : 0;
assign f_v_out_index=(vf) ? p_v_out_index : 0;
wire  p_v_out_valid;
assign d_v_out_valid=(kg||sg) ? p_v_out_valid : 0;
assign f_v_out_valid=(vf) ? p_v_out_valid : 0;
wire  p_v_out_ready;
assign p_v_out_ready=(kg||sg) ? d_v_out_ready : (vf) ? f_v_out_ready : 0;
wire  p_v_busy;
assign d_v_busy=(kg||sg) ? p_v_busy : 0;
assign f_v_busy=(vf) ? p_v_busy : 0;
wire  p_v_done;
assign d_v_done=(kg||sg) ? p_v_done : 0;
assign f_v_done=(vf) ? p_v_done : 0;
wire  p_v_error;
assign d_v_error=(kg||sg) ? p_v_error : 0;
assign f_v_error=(vf) ? p_v_error : 0;
wire  p_v_v_loaded;
assign d_v_v_loaded=(kg||sg) ? p_v_v_loaded : 0;
assign f_v_v_loaded=(vf) ? p_v_v_loaded : 0;
wire  p_v_w_loaded;
assign d_v_w_loaded=(kg||sg) ? p_v_w_loaded : 0;
assign f_v_w_loaded=(vf) ? p_v_w_loaded : 0;
cross_p56_keygen u_kg(
 .clk(clk),
 .rst_n(client_rst_n),
 .profile(pid),
 .in_data(in_data),
 .start(kg_start),
 .in_valid(run&&kg&&in_valid),
 .in_ready(kg_ir),
 .busy(),
 .done(kg_done),
 .error(kg_error),
 .out_data(kg_data),
 .out_valid(kg_ov),
 .out_ready(run&&kg&&out_ready),
 .out_is_pk(kg_pk),
 .out_index(kg_idx),
 .out_last(),
 .d_rst_n(k_d_rst_n),
 .d_request_owner(k_d_request_owner),
 .d_resource_owner(k_d_resource_owner),
 .d_locked(k_d_locked),
 .d_accepted_start(k_d_accepted_start),
 .d_rejected_start(k_d_rejected_start),
 .d_sample_start(k_d_sample_start),
 .d_sample_mode_shake256(k_d_sample_mode_shake256),
 .d_sample_msg_len(k_d_sample_msg_len),
 .d_sample_dsc(k_d_sample_dsc),
 .d_sample_field0(k_d_sample_field0),
 .d_sample_nonzero0(k_d_sample_nonzero0),
 .d_sample_count0(k_d_sample_count0),
 .d_sample_budget0(k_d_sample_budget0),
 .d_sample_field1(k_d_sample_field1),
 .d_sample_nonzero1(k_d_sample_nonzero1),
 .d_sample_count1(k_d_sample_count1),
 .d_sample_budget1(k_d_sample_budget1),
 .d_sample_tail_len(k_d_sample_tail_len),
 .d_sample_in_data(k_d_sample_in_data),
 .d_sample_in_valid(k_d_sample_in_valid),
 .d_sample_in_ready(k_d_sample_in_ready),
 .d_sample_data(k_d_sample_data),
 .d_sample_valid(k_d_sample_valid),
 .d_sample_ready(k_d_sample_ready),
 .d_sample_segment(k_d_sample_segment),
 .d_sample_tail_data(k_d_sample_tail_data),
 .d_sample_tail_valid(k_d_sample_tail_valid),
 .d_sample_tail_ready(k_d_sample_tail_ready),
 .d_sample_busy(k_d_sample_busy),
 .d_sample_done(k_d_sample_done),
 .d_sample_error(k_d_sample_error),
 .d_challenge_start(k_d_challenge_start),
 .d_challenge_mode_shake256(k_d_challenge_mode_shake256),
 .d_challenge_msg_len(k_d_challenge_msg_len),
 .d_challenge_length_t(k_d_challenge_length_t),
 .d_challenge_weight_w(k_d_challenge_weight_w),
 .d_challenge_byte_budget(k_d_challenge_byte_budget),
 .d_challenge_in_data(k_d_challenge_in_data),
 .d_challenge_in_valid(k_d_challenge_in_valid),
 .d_challenge_in_ready(k_d_challenge_in_ready),
 .d_challenge_out_bit(k_d_challenge_out_bit),
 .d_challenge_out_index(k_d_challenge_out_index),
 .d_challenge_out_valid(k_d_challenge_out_valid),
 .d_challenge_out_ready(k_d_challenge_out_ready),
 .d_challenge_busy(k_d_challenge_busy),
 .d_challenge_done(k_d_challenge_done),
 .d_challenge_error(k_d_challenge_error),
 .d_tree_request_owner(k_d_tree_request_owner),
 .d_tree_resource_owner(k_d_tree_resource_owner),
 .d_tree_locked(k_d_tree_locked),
 .d_seed_start(k_d_seed_start),
 .d_seed_profile(k_d_seed_profile),
 .d_seed_in_data(k_d_seed_in_data),
 .d_seed_in_valid(k_d_seed_in_valid),
 .d_seed_in_ready(k_d_seed_in_ready),
 .d_seed_out_data(k_d_seed_out_data),
 .d_seed_out_leaf(k_d_seed_out_leaf),
 .d_seed_out_word(k_d_seed_out_word),
 .d_seed_out_valid(k_d_seed_out_valid),
 .d_seed_out_ready(k_d_seed_out_ready),
 .d_seed_busy(k_d_seed_busy),
 .d_seed_done(k_d_seed_done),
 .d_seed_error(k_d_seed_error),
 .d_merkle_start(k_d_merkle_start),
 .d_merkle_profile(k_d_merkle_profile),
 .d_merkle_in_data(k_d_merkle_in_data),
 .d_merkle_in_valid(k_d_merkle_in_valid),
 .d_merkle_in_ready(k_d_merkle_in_ready),
 .d_merkle_out_data(k_d_merkle_out_data),
 .d_merkle_out_word(k_d_merkle_out_word),
 .d_merkle_out_valid(k_d_merkle_out_valid),
 .d_merkle_out_ready(k_d_merkle_out_ready),
 .d_merkle_busy(k_d_merkle_busy),
 .d_merkle_done(k_d_merkle_done),
 .d_merkle_error(k_d_merkle_error),
 .d_disclosure_start(k_d_disclosure_start),
 .d_disclosure_op(k_d_disclosure_op),
 .d_disclosure_profile(k_d_disclosure_profile),
 .d_disclosure_salt(k_d_disclosure_salt),
 .d_disclosure_payload_words(k_d_disclosure_payload_words),
 .d_disclosure_challenge_bit(k_d_disclosure_challenge_bit),
 .d_disclosure_challenge_valid(k_d_disclosure_challenge_valid),
 .d_disclosure_challenge_ready(k_d_disclosure_challenge_ready),
 .d_disclosure_in_data(k_d_disclosure_in_data),
 .d_disclosure_in_valid(k_d_disclosure_in_valid),
 .d_disclosure_in_ready(k_d_disclosure_in_ready),
 .d_disclosure_out_data(k_d_disclosure_out_data),
 .d_disclosure_out_valid(k_d_disclosure_out_valid),
 .d_disclosure_out_ready(k_d_disclosure_out_ready),
 .d_disclosure_out_node(k_d_disclosure_out_node),
 .d_disclosure_out_word(k_d_disclosure_out_word),
 .d_disclosure_busy(k_d_disclosure_busy),
 .d_disclosure_done(k_d_disclosure_done),
 .d_disclosure_error(k_d_disclosure_error),
 .d_disclosure_published_count(k_d_disclosure_published_count),
 .d_raw_start(k_d_raw_start),
 .d_raw_mode_shake256(k_d_raw_mode_shake256),
 .d_raw_msg_len(k_d_raw_msg_len),
 .d_raw_out_len(k_d_raw_out_len),
 .d_raw_dsc(k_d_raw_dsc),
 .d_raw_in_data(k_d_raw_in_data),
 .d_raw_in_valid(k_d_raw_in_valid),
 .d_raw_in_ready(k_d_raw_in_ready),
 .d_raw_out_data(k_d_raw_out_data),
 .d_raw_out_valid(k_d_raw_out_valid),
 .d_raw_out_ready(k_d_raw_out_ready),
 .d_raw_busy(k_d_raw_busy),
 .d_raw_done(k_d_raw_done),
 .d_raw_error(k_d_raw_error),
 .d_vec_start(k_d_vec_start),
 .d_vec_cmd(k_d_vec_cmd),
 .d_vec_profile(k_d_vec_profile),
 .d_vec_field_sel(k_d_vec_field_sel),
 .d_vec_length(k_d_vec_length),
 .d_vec_in_a(k_d_vec_in_a),
 .d_vec_in_b(k_d_vec_in_b),
 .d_vec_in_valid(k_d_vec_in_valid),
 .d_vec_in_ready(k_d_vec_in_ready),
 .d_vec_out_data(k_d_vec_out_data),
 .d_vec_out_index(k_d_vec_out_index),
 .d_vec_out_valid(k_d_vec_out_valid),
 .d_vec_out_ready(k_d_vec_out_ready),
 .d_vec_busy(k_d_vec_busy),
 .d_vec_done(k_d_vec_done),
 .d_vec_error(k_d_vec_error),
 .d_vec_v_loaded(k_d_vec_v_loaded),
 .d_vec_w_loaded(k_d_vec_w_loaded)
);

cross_p56_sign u_sg(
 .clk(clk),
 .rst_n(client_rst_n),
 .profile(pid),
 .in_data(in_data),
 .start(sg_start),
 .in_valid(run&&sg&&in_valid),
 .in_ready(sg_ir),
 .busy(),
 .done(sg_done),
 .error(sg_error),
 .message_len(mlen),
 .out_data(sg_data),
 .out_valid(sg_ov),
 .out_ready(run&&sg&&out_ready),
 .out_index(sg_idx),
 .out_kind(sg_kind),
 .mem_valid(sg_mv),
 .mem_ready(run&&sg&&mem_ready),
 .mem_addr(sg_ma),
 .mem_wdata(sg_wd),
 .mem_wstrb(sg_ws),
 .mem_rvalid(run&&sg&&mem_rvalid),
 .mem_rready(sg_rr),
 .mem_rdata(mem_rdata),
 .d_rst_n(s_d_rst_n),
 .d_request_owner(s_d_request_owner),
 .d_resource_owner(s_d_resource_owner),
 .d_locked(s_d_locked),
 .d_accepted_start(s_d_accepted_start),
 .d_rejected_start(s_d_rejected_start),
 .d_sample_start(s_d_sample_start),
 .d_sample_mode_shake256(s_d_sample_mode_shake256),
 .d_sample_msg_len(s_d_sample_msg_len),
 .d_sample_dsc(s_d_sample_dsc),
 .d_sample_field0(s_d_sample_field0),
 .d_sample_nonzero0(s_d_sample_nonzero0),
 .d_sample_count0(s_d_sample_count0),
 .d_sample_budget0(s_d_sample_budget0),
 .d_sample_field1(s_d_sample_field1),
 .d_sample_nonzero1(s_d_sample_nonzero1),
 .d_sample_count1(s_d_sample_count1),
 .d_sample_budget1(s_d_sample_budget1),
 .d_sample_tail_len(s_d_sample_tail_len),
 .d_sample_in_data(s_d_sample_in_data),
 .d_sample_in_valid(s_d_sample_in_valid),
 .d_sample_in_ready(s_d_sample_in_ready),
 .d_sample_data(s_d_sample_data),
 .d_sample_valid(s_d_sample_valid),
 .d_sample_ready(s_d_sample_ready),
 .d_sample_segment(s_d_sample_segment),
 .d_sample_tail_data(s_d_sample_tail_data),
 .d_sample_tail_valid(s_d_sample_tail_valid),
 .d_sample_tail_ready(s_d_sample_tail_ready),
 .d_sample_busy(s_d_sample_busy),
 .d_sample_done(s_d_sample_done),
 .d_sample_error(s_d_sample_error),
 .d_challenge_start(s_d_challenge_start),
 .d_challenge_mode_shake256(s_d_challenge_mode_shake256),
 .d_challenge_msg_len(s_d_challenge_msg_len),
 .d_challenge_length_t(s_d_challenge_length_t),
 .d_challenge_weight_w(s_d_challenge_weight_w),
 .d_challenge_byte_budget(s_d_challenge_byte_budget),
 .d_challenge_in_data(s_d_challenge_in_data),
 .d_challenge_in_valid(s_d_challenge_in_valid),
 .d_challenge_in_ready(s_d_challenge_in_ready),
 .d_challenge_out_bit(s_d_challenge_out_bit),
 .d_challenge_out_index(s_d_challenge_out_index),
 .d_challenge_out_valid(s_d_challenge_out_valid),
 .d_challenge_out_ready(s_d_challenge_out_ready),
 .d_challenge_busy(s_d_challenge_busy),
 .d_challenge_done(s_d_challenge_done),
 .d_challenge_error(s_d_challenge_error),
 .d_tree_request_owner(s_d_tree_request_owner),
 .d_tree_resource_owner(s_d_tree_resource_owner),
 .d_tree_locked(s_d_tree_locked),
 .d_seed_start(s_d_seed_start),
 .d_seed_profile(s_d_seed_profile),
 .d_seed_in_data(s_d_seed_in_data),
 .d_seed_in_valid(s_d_seed_in_valid),
 .d_seed_in_ready(s_d_seed_in_ready),
 .d_seed_out_data(s_d_seed_out_data),
 .d_seed_out_leaf(s_d_seed_out_leaf),
 .d_seed_out_word(s_d_seed_out_word),
 .d_seed_out_valid(s_d_seed_out_valid),
 .d_seed_out_ready(s_d_seed_out_ready),
 .d_seed_busy(s_d_seed_busy),
 .d_seed_done(s_d_seed_done),
 .d_seed_error(s_d_seed_error),
 .d_merkle_start(s_d_merkle_start),
 .d_merkle_profile(s_d_merkle_profile),
 .d_merkle_in_data(s_d_merkle_in_data),
 .d_merkle_in_valid(s_d_merkle_in_valid),
 .d_merkle_in_ready(s_d_merkle_in_ready),
 .d_merkle_out_data(s_d_merkle_out_data),
 .d_merkle_out_word(s_d_merkle_out_word),
 .d_merkle_out_valid(s_d_merkle_out_valid),
 .d_merkle_out_ready(s_d_merkle_out_ready),
 .d_merkle_busy(s_d_merkle_busy),
 .d_merkle_done(s_d_merkle_done),
 .d_merkle_error(s_d_merkle_error),
 .d_disclosure_start(s_d_disclosure_start),
 .d_disclosure_op(s_d_disclosure_op),
 .d_disclosure_profile(s_d_disclosure_profile),
 .d_disclosure_salt(s_d_disclosure_salt),
 .d_disclosure_payload_words(s_d_disclosure_payload_words),
 .d_disclosure_challenge_bit(s_d_disclosure_challenge_bit),
 .d_disclosure_challenge_valid(s_d_disclosure_challenge_valid),
 .d_disclosure_challenge_ready(s_d_disclosure_challenge_ready),
 .d_disclosure_in_data(s_d_disclosure_in_data),
 .d_disclosure_in_valid(s_d_disclosure_in_valid),
 .d_disclosure_in_ready(s_d_disclosure_in_ready),
 .d_disclosure_out_data(s_d_disclosure_out_data),
 .d_disclosure_out_valid(s_d_disclosure_out_valid),
 .d_disclosure_out_ready(s_d_disclosure_out_ready),
 .d_disclosure_out_node(s_d_disclosure_out_node),
 .d_disclosure_out_word(s_d_disclosure_out_word),
 .d_disclosure_busy(s_d_disclosure_busy),
 .d_disclosure_done(s_d_disclosure_done),
 .d_disclosure_error(s_d_disclosure_error),
 .d_disclosure_published_count(s_d_disclosure_published_count),
 .d_raw_start(s_d_raw_start),
 .d_raw_mode_shake256(s_d_raw_mode_shake256),
 .d_raw_msg_len(s_d_raw_msg_len),
 .d_raw_out_len(s_d_raw_out_len),
 .d_raw_dsc(s_d_raw_dsc),
 .d_raw_in_data(s_d_raw_in_data),
 .d_raw_in_valid(s_d_raw_in_valid),
 .d_raw_in_ready(s_d_raw_in_ready),
 .d_raw_out_data(s_d_raw_out_data),
 .d_raw_out_valid(s_d_raw_out_valid),
 .d_raw_out_ready(s_d_raw_out_ready),
 .d_raw_busy(s_d_raw_busy),
 .d_raw_done(s_d_raw_done),
 .d_raw_error(s_d_raw_error),
 .d_vec_start(s_d_vec_start),
 .d_vec_cmd(s_d_vec_cmd),
 .d_vec_profile(s_d_vec_profile),
 .d_vec_field_sel(s_d_vec_field_sel),
 .d_vec_length(s_d_vec_length),
 .d_vec_in_a(s_d_vec_in_a),
 .d_vec_in_b(s_d_vec_in_b),
 .d_vec_in_valid(s_d_vec_in_valid),
 .d_vec_in_ready(s_d_vec_in_ready),
 .d_vec_out_data(s_d_vec_out_data),
 .d_vec_out_index(s_d_vec_out_index),
 .d_vec_out_valid(s_d_vec_out_valid),
 .d_vec_out_ready(s_d_vec_out_ready),
 .d_vec_busy(s_d_vec_busy),
 .d_vec_done(s_d_vec_done),
 .d_vec_error(s_d_vec_error),
 .d_vec_v_loaded(s_d_vec_v_loaded),
 .d_vec_w_loaded(s_d_vec_w_loaded),
 .c_rst_n(s_c_rst_n),
 .c_start(s_c_start),
 .c_mode_shake256(s_c_mode_shake256),
 .c_msg_len(s_c_msg_len),
 .c_out_len(s_c_out_len),
 .c_dsc(s_c_dsc),
 .c_in_data(s_c_in_data),
 .c_in_valid(s_c_in_valid),
 .c_in_ready(s_c_in_ready),
 .c_out_data(s_c_out_data),
 .c_out_valid(s_c_out_valid),
 .c_out_ready(s_c_out_ready),
 .c_busy(s_c_busy),
 .c_done(s_c_done),
 .c_error(s_c_error),
 .c_active(s_c_active)
);

cross_p56_verify u_vf(
 .clk(clk),
 .rst_n(client_rst_n),
 .profile(pid),
 .in_data(in_data),
 .start(vf_start),
 .in_valid(run&&vf&&in_valid),
 .in_ready(vf_ir),
 .busy(),
 .done(vf_done),
 .error(vf_error),
 .pk_len(pklen),
 .message_len(mlen),
 .signature_len(siglen),
 .in_last(in_last),
 .verified(vf_verified),
 .mem_valid(vf_mv),
 .mem_ready(run&&vf&&mem_ready),
 .mem_addr(vf_ma),
 .mem_wdata(vf_wd),
 .mem_wstrb(vf_ws),
 .mem_rvalid(run&&vf&&mem_rvalid),
 .mem_rready(vf_rr),
 .mem_rdata(mem_rdata),
 .x_rst_n(f_x_rst_n),
 .x_start(f_x_start),
 .x_mode_shake256(f_x_mode_shake256),
 .x_msg_len(f_x_msg_len),
 .x_out_len(f_x_out_len),
 .x_dsc(f_x_dsc),
 .x_in_data(f_x_in_data),
 .x_in_valid(f_x_in_valid),
 .x_in_ready(f_x_in_ready),
 .x_out_data(f_x_out_data),
 .x_out_valid(f_x_out_valid),
 .x_out_ready(f_x_out_ready),
 .x_busy(f_x_busy),
 .x_done(f_x_done),
 .x_error(f_x_error),
 .m_rst_n(f_m_rst_n),
 .m_wr_valid(f_m_wr_valid),
 .m_wr_ready(f_m_wr_ready),
 .m_wr_bank(f_m_wr_bank),
 .m_wr_node(f_m_wr_node),
 .m_wr_word(f_m_wr_word),
 .m_wr_data(f_m_wr_data),
 .m_wr_error(f_m_wr_error),
 .m_rd_valid(f_m_rd_valid),
 .m_rd_ready(f_m_rd_ready),
 .m_rd_bank(f_m_rd_bank),
 .m_rd_node(f_m_rd_node),
 .m_rd_word(f_m_rd_word),
 .m_rsp_valid(f_m_rsp_valid),
 .m_rsp_ready(f_m_rsp_ready),
 .m_rsp_data(f_m_rsp_data),
 .m_rsp_error(f_m_rsp_error),
 .v_rst_n(f_v_rst_n),
 .v_start(f_v_start),
 .v_cmd(f_v_cmd),
 .v_profile(f_v_profile),
 .v_field_sel(f_v_field_sel),
 .v_length(f_v_length),
 .v_in_a(f_v_in_a),
 .v_in_b(f_v_in_b),
 .v_in_valid(f_v_in_valid),
 .v_in_ready(f_v_in_ready),
 .v_out_data(f_v_out_data),
 .v_out_index(f_v_out_index),
 .v_out_valid(f_v_out_valid),
 .v_out_ready(f_v_out_ready),
 .v_busy(f_v_busy),
 .v_done(f_v_done),
 .v_error(f_v_error),
 .v_v_loaded(f_v_v_loaded),
 .v_w_loaded(f_v_w_loaded)
);

cross_p56_datapath u_dp(
 .clk(clk),
 .rst_n(p_d_rst_n),
 .request_owner(p_d_request_owner),
 .resource_owner(p_d_resource_owner),
 .locked(p_d_locked),
 .accepted_start(p_d_accepted_start),
 .rejected_start(p_d_rejected_start),
 .sample_start(p_d_sample_start),
 .sample_mode_shake256(p_d_sample_mode_shake256),
 .sample_msg_len(p_d_sample_msg_len),
 .sample_dsc(p_d_sample_dsc),
 .sample_field0(p_d_sample_field0),
 .sample_nonzero0(p_d_sample_nonzero0),
 .sample_count0(p_d_sample_count0),
 .sample_budget0(p_d_sample_budget0),
 .sample_field1(p_d_sample_field1),
 .sample_nonzero1(p_d_sample_nonzero1),
 .sample_count1(p_d_sample_count1),
 .sample_budget1(p_d_sample_budget1),
 .sample_tail_len(p_d_sample_tail_len),
 .sample_in_data(p_d_sample_in_data),
 .sample_in_valid(p_d_sample_in_valid),
 .sample_in_ready(p_d_sample_in_ready),
 .sample_data(p_d_sample_data),
 .sample_valid(p_d_sample_valid),
 .sample_ready(p_d_sample_ready),
 .sample_segment(p_d_sample_segment),
 .sample_tail_data(p_d_sample_tail_data),
 .sample_tail_valid(p_d_sample_tail_valid),
 .sample_tail_ready(p_d_sample_tail_ready),
 .sample_busy(p_d_sample_busy),
 .sample_done(p_d_sample_done),
 .sample_error(p_d_sample_error),
 .challenge_start(p_d_challenge_start),
 .challenge_mode_shake256(p_d_challenge_mode_shake256),
 .challenge_msg_len(p_d_challenge_msg_len),
 .challenge_length_t(p_d_challenge_length_t),
 .challenge_weight_w(p_d_challenge_weight_w),
 .challenge_byte_budget(p_d_challenge_byte_budget),
 .challenge_in_data(p_d_challenge_in_data),
 .challenge_in_valid(p_d_challenge_in_valid),
 .challenge_in_ready(p_d_challenge_in_ready),
 .challenge_out_bit(p_d_challenge_out_bit),
 .challenge_out_index(p_d_challenge_out_index),
 .challenge_out_valid(p_d_challenge_out_valid),
 .challenge_out_ready(p_d_challenge_out_ready),
 .challenge_busy(p_d_challenge_busy),
 .challenge_done(p_d_challenge_done),
 .challenge_error(p_d_challenge_error),
 .tree_request_owner(p_d_tree_request_owner),
 .tree_resource_owner(p_d_tree_resource_owner),
 .tree_locked(p_d_tree_locked),
 .seed_start(p_d_seed_start),
 .seed_profile(p_d_seed_profile),
 .seed_in_data(p_d_seed_in_data),
 .seed_in_valid(p_d_seed_in_valid),
 .seed_in_ready(p_d_seed_in_ready),
 .seed_out_data(p_d_seed_out_data),
 .seed_out_leaf(p_d_seed_out_leaf),
 .seed_out_word(p_d_seed_out_word),
 .seed_out_valid(p_d_seed_out_valid),
 .seed_out_ready(p_d_seed_out_ready),
 .seed_busy(p_d_seed_busy),
 .seed_done(p_d_seed_done),
 .seed_error(p_d_seed_error),
 .merkle_start(p_d_merkle_start),
 .merkle_profile(p_d_merkle_profile),
 .merkle_in_data(p_d_merkle_in_data),
 .merkle_in_valid(p_d_merkle_in_valid),
 .merkle_in_ready(p_d_merkle_in_ready),
 .merkle_out_data(p_d_merkle_out_data),
 .merkle_out_word(p_d_merkle_out_word),
 .merkle_out_valid(p_d_merkle_out_valid),
 .merkle_out_ready(p_d_merkle_out_ready),
 .merkle_busy(p_d_merkle_busy),
 .merkle_done(p_d_merkle_done),
 .merkle_error(p_d_merkle_error),
 .disclosure_start(p_d_disclosure_start),
 .disclosure_op(p_d_disclosure_op),
 .disclosure_profile(p_d_disclosure_profile),
 .disclosure_salt(p_d_disclosure_salt),
 .disclosure_payload_words(p_d_disclosure_payload_words),
 .disclosure_challenge_bit(p_d_disclosure_challenge_bit),
 .disclosure_challenge_valid(p_d_disclosure_challenge_valid),
 .disclosure_challenge_ready(p_d_disclosure_challenge_ready),
 .disclosure_in_data(p_d_disclosure_in_data),
 .disclosure_in_valid(p_d_disclosure_in_valid),
 .disclosure_in_ready(p_d_disclosure_in_ready),
 .disclosure_out_data(p_d_disclosure_out_data),
 .disclosure_out_valid(p_d_disclosure_out_valid),
 .disclosure_out_ready(p_d_disclosure_out_ready),
 .disclosure_out_node(p_d_disclosure_out_node),
 .disclosure_out_word(p_d_disclosure_out_word),
 .disclosure_busy(p_d_disclosure_busy),
 .disclosure_done(p_d_disclosure_done),
 .disclosure_error(p_d_disclosure_error),
 .disclosure_published_count(p_d_disclosure_published_count),
 .raw_start(p_d_raw_start),
 .raw_mode_shake256(p_d_raw_mode_shake256),
 .raw_msg_len(p_d_raw_msg_len),
 .raw_out_len(p_d_raw_out_len),
 .raw_dsc(p_d_raw_dsc),
 .raw_in_data(p_d_raw_in_data),
 .raw_in_valid(p_d_raw_in_valid),
 .raw_in_ready(p_d_raw_in_ready),
 .raw_out_data(p_d_raw_out_data),
 .raw_out_valid(p_d_raw_out_valid),
 .raw_out_ready(p_d_raw_out_ready),
 .raw_busy(p_d_raw_busy),
 .raw_done(p_d_raw_done),
 .raw_error(p_d_raw_error),
 .vec_start(p_d_vec_start),
 .vec_cmd(p_d_vec_cmd),
 .vec_profile(p_d_vec_profile),
 .vec_field_sel(p_d_vec_field_sel),
 .vec_length(p_d_vec_length),
 .vec_in_a(p_d_vec_in_a),
 .vec_in_b(p_d_vec_in_b),
 .vec_in_valid(p_d_vec_in_valid),
 .vec_in_ready(p_d_vec_in_ready),
 .vec_out_data(p_d_vec_out_data),
 .vec_out_index(p_d_vec_out_index),
 .vec_out_valid(p_d_vec_out_valid),
 .vec_out_ready(p_d_vec_out_ready),
 .vec_busy(p_d_vec_busy),
 .vec_done(p_d_vec_done),
 .vec_error(p_d_vec_error),
 .vec_v_loaded(p_d_vec_v_loaded),
 .vec_w_loaded(p_d_vec_w_loaded),
 .m_rst_n(d_m_rst_n),
 .m_wr_valid(d_m_wr_valid),
 .m_wr_ready(d_m_wr_ready),
 .m_wr_bank(d_m_wr_bank),
 .m_wr_node(d_m_wr_node),
 .m_wr_word(d_m_wr_word),
 .m_wr_data(d_m_wr_data),
 .m_wr_error(d_m_wr_error),
 .m_rd_valid(d_m_rd_valid),
 .m_rd_ready(d_m_rd_ready),
 .m_rd_bank(d_m_rd_bank),
 .m_rd_node(d_m_rd_node),
 .m_rd_word(d_m_rd_word),
 .m_rsp_valid(d_m_rsp_valid),
 .m_rsp_ready(d_m_rsp_ready),
 .m_rsp_data(d_m_rsp_data),
 .m_rsp_error(d_m_rsp_error),
 .x_rst_n(d_x_rst_n),
 .x_start(d_x_start),
 .x_mode_shake256(d_x_mode_shake256),
 .x_msg_len(d_x_msg_len),
 .x_out_len(d_x_out_len),
 .x_dsc(d_x_dsc),
 .x_in_data(d_x_in_data),
 .x_in_valid(d_x_in_valid),
 .x_in_ready(d_x_in_ready),
 .x_out_data(d_x_out_data),
 .x_out_valid(d_x_out_valid),
 .x_out_ready(d_x_out_ready),
 .x_busy(d_x_busy),
 .x_done(d_x_done),
 .x_error(d_x_error),
 .v_rst_n(d_v_rst_n),
 .v_start(d_v_start),
 .v_cmd(d_v_cmd),
 .v_profile(d_v_profile),
 .v_field_sel(d_v_field_sel),
 .v_length(d_v_length),
 .v_in_a(d_v_in_a),
 .v_in_b(d_v_in_b),
 .v_in_valid(d_v_in_valid),
 .v_in_ready(d_v_in_ready),
 .v_out_data(d_v_out_data),
 .v_out_index(d_v_out_index),
 .v_out_valid(d_v_out_valid),
 .v_out_ready(d_v_out_ready),
 .v_busy(d_v_busy),
 .v_done(d_v_done),
 .v_error(d_v_error),
 .v_v_loaded(d_v_v_loaded),
 .v_w_loaded(d_v_w_loaded)
);

cross_shake_dsc #(.MSG_W(18), .INPUT_PIPELINE(1)) u_shake(
 .clk(clk),
 .rst_n(p_x_rst_n),
 .start(p_x_start),
 .mode_shake256(p_x_mode_shake256),
 .msg_len(p_x_msg_len),
 .out_len(p_x_out_len),
 .dsc(p_x_dsc),
 .in_data(p_x_in_data),
 .in_valid(p_x_in_valid),
 .in_ready(p_x_in_ready),
 .out_data(p_x_out_data),
 .out_valid(p_x_out_valid),
 .out_ready(p_x_out_ready),
 .busy(p_x_busy),
 .done(p_x_done),
 .error(p_x_error)
);

cross_tree_memory u_tree(
 .clk(clk),
 .rst_n(p_m_rst_n),
 .wr_valid(p_m_wr_valid),
 .wr_ready(p_m_wr_ready),
 .wr_bank(p_m_wr_bank),
 .wr_node(p_m_wr_node),
 .wr_word(p_m_wr_word),
 .wr_data(p_m_wr_data),
 .wr_error(p_m_wr_error),
 .rd_valid(p_m_rd_valid),
 .rd_ready(p_m_rd_ready),
 .rd_bank(p_m_rd_bank),
 .rd_node(p_m_rd_node),
 .rd_word(p_m_rd_word),
 .rsp_valid(p_m_rsp_valid),
 .rsp_ready(p_m_rsp_ready),
 .rsp_data(p_m_rsp_data),
 .rsp_error(p_m_rsp_error)
);

wire [1:0] af,ao; wire [8:0] aa,ab,ar; wire av;
cross_arithmetic_unit_timing u_alu(clk,af,ao,aa,ab,ar,av);
cross_vector_engine u_vec(
 .clk(clk),
 .rst_n(p_v_rst_n),
 .start(p_v_start),
 .cmd(p_v_cmd),
 .profile(p_v_profile),
 .field_sel(p_v_field_sel),
 .length(p_v_length),
 .in_a(p_v_in_a),
 .in_b(p_v_in_b),
 .in_valid(p_v_in_valid),
 .in_ready(p_v_in_ready),
 .out_data(p_v_out_data),
 .out_index(p_v_out_index),
 .out_valid(p_v_out_valid),
 .out_ready(p_v_out_ready),
 .busy(p_v_busy),
 .done(p_v_done),
 .error(p_v_error),
 .v_loaded(p_v_v_loaded),
 .w_loaded(p_v_w_loaded),
 .arith_field(af),
 .arith_op(ao),
 .arith_a(aa),
 .arith_b(ab),
 .arith_result(ar),
 .arith_valid(av)
);

