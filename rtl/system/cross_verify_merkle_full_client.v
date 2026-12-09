module cross_verify_merkle_full_client(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] payload_words,
    input wire [31:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output wire [31:0] out_data,
    output wire [10:0] out_node,
    output wire [3:0] out_word,
    output wire out_valid,
    input wire out_ready,
    output wire [10:0] published_count,
    output wire busy,
    output reg done,error
,
output wire bus_x_rst_n,
output wire bus_x_start,
output wire bus_x_mode_shake256,
output wire [17:0] bus_x_msg_len,
output wire [15:0] bus_x_out_len,
output wire [15:0] bus_x_dsc,
output wire [7:0] bus_x_in_data,
output wire bus_x_in_valid,
output wire bus_x_out_ready,
input wire bus_x_in_ready,
input wire [7:0] bus_x_out_data,
input wire bus_x_out_valid,
input wire bus_x_busy,
input wire bus_x_done,
input wire bus_x_error,
output wire bus_m_rst_n,
output wire bus_m_wr_valid,
output wire bus_m_wr_bank,
output wire [10:0] bus_m_wr_node,
output wire [3:0] bus_m_wr_word,
output wire [31:0] bus_m_wr_data,
output wire bus_m_rd_valid,
output wire bus_m_rd_bank,
output wire [10:0] bus_m_rd_node,
output wire [3:0] bus_m_rd_word,
output wire bus_m_rsp_ready,
input wire bus_m_wr_ready,
input wire bus_m_wr_error,
input wire bus_m_rd_ready,
input wire bus_m_rsp_valid,
input wire [31:0] bus_m_rsp_data,
input wire bus_m_rsp_error);

// Input order:
// T mask words
// Hidden cmt_0 words in round order
// Padded Merkle proof

localparam IDLE=0,CONFIG=1,MASK=2,
           SCAN_RD=3,SCAN_USE=4,
           LEAF=5,NEXT_ROUND=6,
           LAUNCH=7,CH_RD=8,CH_SEND=9,
           RUN=10,ABORT=11;

reg [3:0] state;
reg [4:0] pid;
reg [15:0] declared;
reg [10:0] round_idx,weight;
reg [3:0] word_idx;

wire cfg_valid;
wire [10:0] t,w,leaf_addr;
wire [5:0] seed_bytes;
wire [15:0] proof_words;

cross_disclosure_layout cfg(
    .profile(pid),
    .node_index(11'd0),
    .round_index(round_idx),
    .cfg_valid(cfg_valid),
    .cfg_fast(),
    .cfg_t(t),
    .cfg_nodes(),
    .cfg_weight(w),
    .cfg_slots(),
    .cfg_seed_bytes(seed_bytes),
    .cfg_seed_payload(),
    .cfg_hash_payload(proof_words),
    .leaf_addr(leaf_addr),
    .father_addr(),
    .first_child(),
    .has_child(),
    .fast_parent(),
    .fast_child(),
    .fast_msg_len()
);

// Store fixed-weight challenge mask.

wire mask_q;

cross_sdp_ram #(
    .DATA_WIDTH(1),
    .ADDR_WIDTH(10),
    .DEPTH(1024)
) mask_ram(
    .clk(clk),
    .wr_en(state==MASK && in_valid &&
           in_data[31:1]==0),
    .wr_addr(round_idx[9:0]),
    .wr_data(in_data[0]),
    .rd_en(state==SCAN_RD || state==CH_RD),
    .rd_addr(round_idx[9:0]),
    .rd_data(mask_q)
);

wire dp_rst_n=rst_n && state!=ABORT;

wire ch_ready,data_ready,root_valid;
wire ctrl_done,ctrl_error;

wire [10:0] core_count;
reg count_valid;

assign published_count =
    count_valid ? core_count : 11'd0;

// Shared tree memory interface.

wire mem_wr_valid,mem_wr_ready;
wire mem_wr_bank,mem_wr_error;
wire [10:0] mem_wr_node,mem_rd_node;
wire [3:0] mem_wr_word,mem_rd_word;
wire [31:0] mem_wr_data,mem_rsp_data;
wire mem_rd_valid,mem_rd_ready,mem_rd_bank;
wire mem_rsp_valid,mem_rsp_ready,mem_rsp_error;

// SHAKE interface.

wire shake_start,shake_mode;
wire shake_in_valid,shake_in_ready;
wire shake_out_valid,shake_out_ready;
wire shake_busy,shake_done,shake_error;
wire [15:0] shake_msg_len,shake_out_len,shake_dsc;
wire [7:0] shake_in_data,shake_out_data;

assign busy=state!=IDLE;

assign in_ready =
    state==MASK ||
    (state==LEAF && mem_wr_ready) ||
    (state==RUN && data_ready);

assign out_valid=state==RUN && root_valid;

// Existing Merkle reconstruction controller.
// op=3 selects root reconstruction.

cross_tree_disclosure_ctrl core(
    .clk(clk),
    .rst_n(dp_rst_n),
    .start(state==LAUNCH),
    .op(2'd3),
    .profile(pid),
    .salt(512'd0),
    .payload_words(declared),

    .challenge_bit(mask_q),
    .challenge_valid(state==CH_SEND),
    .challenge_ready(ch_ready),

    .in_data(in_data),
    .in_valid(state==RUN && in_valid),
    .in_ready(data_ready),

    .out_data(out_data),
    .out_valid(root_valid),
    .out_ready(state==RUN && out_ready),
    .out_node(out_node),
    .out_word(out_word),

    .busy(),
    .done(ctrl_done),
    .error(ctrl_error),
    .published_count(core_count),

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

// Preload hidden commitments into hash bank.
// Afterwards, transfer ownership to Merkle controller.



// Existing domain-separated SHAKE engine.



// Verify Merkle control FSM.

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE;
        pid<=0;
        declared<=0;
        round_idx<=0;
        weight<=0;
        word_idx<=0;
        done<=0;
        error<=0;
        count_valid<=0;

    end else begin
        done<=0;
        error<=0;

        case(state)

          IDLE: if(start) begin
              pid<=profile;
              declared<=payload_words;
              round_idx<=0;
              weight<=0;
              word_idx<=0;
              count_valid<=0;
              state<=CONFIG;
          end

          CONFIG: begin
              if(!cfg_valid ||
                 proof_words==0 ||
                 declared!=proof_words)
                  state<=ABORT;
              else
                  state<=MASK;
          end

          MASK: if(in_valid) begin
              if(in_data[31:1]!=0)
                  state<=ABORT;
              else begin
                  weight<=weight+{10'd0,in_data[0]};

                  if(round_idx==t-1'b1) begin
                      round_idx<=0;

                      if(weight+{10'd0,in_data[0]}!=w)
                          state<=ABORT;
                      else
                          state<=SCAN_RD;

                  end else
                      round_idx<=round_idx+1'b1;
              end
          end

          SCAN_RD:
              state<=SCAN_USE;

          SCAN_USE: begin
              word_idx<=0;

              // bit=0: reconstructed cmt_0
              // bit=1: supplied by Merkle proof

              state<=mask_q ? NEXT_ROUND : LEAF;
          end

          LEAF: if(in_valid && mem_wr_ready) begin
              if({1'b0,word_idx}==
                 ((seed_bytes>>1)-1'b1))
                  state<=NEXT_ROUND;
              else
                  word_idx<=word_idx+1'b1;
          end

          NEXT_ROUND: begin
              if(mem_wr_error)
                  state<=ABORT;

              else if(round_idx==t-1'b1) begin
                  round_idx<=0;
                  state<=LAUNCH;
              end else begin
                  round_idx<=round_idx+1'b1;
                  state<=SCAN_RD;
              end
          end

          LAUNCH: begin
              count_valid<=1;
              state<=CH_RD;
          end

          CH_RD:
              state<=CH_SEND;

          CH_SEND: if(ch_ready) begin
              if(round_idx==t-1'b1)
                  state<=RUN;
              else begin
                  round_idx<=round_idx+1'b1;
                  state<=CH_RD;
              end
          end

          RUN: if(ctrl_done) begin
              done<=1;
              error<=ctrl_error;
              state<=IDLE;
          end

          ABORT: begin
              done<=1;
              error<=1;
              state<=IDLE;
          end

          default:
              state<=ABORT;

        endcase
    end
end


assign bus_x_rst_n=dp_rst_n;
assign bus_x_start=shake_start;
assign bus_x_mode_shake256=shake_mode;
wire [15:0] compat_bus_x_msg_len = shake_msg_len;
assign bus_x_msg_len={2'b0,compat_bus_x_msg_len};
assign bus_x_out_len=shake_out_len;
assign bus_x_dsc=shake_dsc;
assign bus_x_in_data=shake_in_data;
assign bus_x_in_valid=shake_in_valid;
assign bus_x_out_ready=shake_out_ready;
assign shake_in_ready=bus_x_in_ready;
assign shake_out_data=bus_x_out_data;
assign shake_out_valid=bus_x_out_valid;
assign shake_busy=bus_x_busy;
assign shake_done=bus_x_done;
assign shake_error=bus_x_error;
assign bus_m_rst_n=dp_rst_n;
assign bus_m_wr_valid=state==LEAF ? in_valid : mem_wr_valid;
assign bus_m_wr_bank=state==LEAF ? 1'b1 : mem_wr_bank;
assign bus_m_wr_node=state==LEAF ? leaf_addr : mem_wr_node;
assign bus_m_wr_word=state==LEAF ? word_idx : mem_wr_word;
assign bus_m_wr_data=state==LEAF ? in_data : mem_wr_data;
assign bus_m_rd_valid=mem_rd_valid;
assign bus_m_rd_bank=mem_rd_bank;
assign bus_m_rd_node=mem_rd_node;
assign bus_m_rd_word=mem_rd_word;
assign bus_m_rsp_ready=mem_rsp_ready;
assign mem_wr_ready=bus_m_wr_ready;
assign mem_wr_error=bus_m_wr_error;
assign mem_rd_ready=bus_m_rd_ready;
assign mem_rsp_valid=bus_m_rsp_valid;
assign mem_rsp_data=bus_m_rsp_data;
assign mem_rsp_error=bus_m_rsp_error;
endmodule
