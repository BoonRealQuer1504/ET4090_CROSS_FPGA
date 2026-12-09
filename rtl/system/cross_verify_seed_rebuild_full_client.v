module cross_verify_seed_rebuild_full_client(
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
// Input order: salt words, T challenge bits, padded path.
localparam IDLE=0,CONFIG=1,SALT=2,LAUNCH=3,RUN=4,ABORT=5;
reg [2:0] state;
reg [4:0] pid,salt_idx;
reg [15:0] declared;
reg [511:0] salt;
wire cfg_valid;
wire [5:0] seed_bytes;
wire [15:0] path_words;

cross_disclosure_layout cfg(
 .profile(pid),.node_index(11'd0),.round_index(11'd0),
 .cfg_valid(cfg_valid),.cfg_fast(),.cfg_t(),.cfg_nodes(),
 .cfg_weight(),.cfg_slots(),.cfg_seed_bytes(seed_bytes),
 .cfg_seed_payload(path_words),.cfg_hash_payload(),
 .leaf_addr(),.father_addr(),.first_child(),.has_child(),
 .fast_parent(),.fast_child(),.fast_msg_len());

wire dp_rst_n=rst_n && state!=ABORT;
wire ch_ready,data_ready,seed_valid,ctrl_done,ctrl_error;
wire canonical_bit=(in_data[31:1]==0);

assign busy=(state!=IDLE);
assign in_ready=state==SALT ||
                (state==RUN && (ch_ready || data_ready));
assign out_valid=state==RUN && seed_valid;

wire mem_wr_valid,mem_wr_ready,mem_wr_bank,mem_wr_error;
wire [10:0] mem_wr_node,mem_rd_node;
wire [3:0] mem_wr_word,mem_rd_word;
wire [31:0] mem_wr_data,mem_rsp_data;
wire mem_rd_valid,mem_rd_ready,mem_rd_bank;
wire mem_rsp_valid,mem_rsp_ready,mem_rsp_error;

wire shake_start,shake_mode,shake_in_valid,shake_in_ready;
wire shake_out_valid,shake_out_ready,shake_busy;
wire shake_done,shake_error;
wire [15:0] shake_msg_len,shake_out_len,shake_dsc;
wire [7:0] shake_in_data,shake_out_data;

cross_tree_disclosure_ctrl core(
 .clk(clk),.rst_n(dp_rst_n),.start(state==LAUNCH),
 .op(2'd1),.profile(pid),.salt(salt),
 .payload_words(declared),
 .challenge_bit(in_data[0]),
 .challenge_valid(state==RUN && in_valid && canonical_bit),
 .challenge_ready(ch_ready),.in_data(in_data),
 .in_valid(state==RUN && in_valid && !ch_ready),
 .in_ready(data_ready),
 .out_data(out_data),.out_valid(seed_valid),
 .out_ready(state==RUN && out_ready),
 .out_node(out_node),.out_word(out_word),
 .busy(),.done(ctrl_done),.error(ctrl_error),
 .published_count(published_count),
 .mem_wr_valid(mem_wr_valid),.mem_wr_ready(mem_wr_ready),
 .mem_wr_bank(mem_wr_bank),.mem_wr_node(mem_wr_node),
 .mem_wr_word(mem_wr_word),.mem_wr_data(mem_wr_data),
 .mem_wr_error(mem_wr_error),
 .mem_rd_valid(mem_rd_valid),.mem_rd_ready(mem_rd_ready),
 .mem_rd_bank(mem_rd_bank),.mem_rd_node(mem_rd_node),
 .mem_rd_word(mem_rd_word),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),
 .mem_rsp_data(mem_rsp_data),.mem_rsp_error(mem_rsp_error),
 .shake_start(shake_start),.shake_mode(shake_mode),
 .shake_msg_len(shake_msg_len),.shake_out_len(shake_out_len),
 .shake_dsc(shake_dsc),
 .shake_in_data(shake_in_data),.shake_in_valid(shake_in_valid),
 .shake_in_ready(shake_in_ready),.shake_out_data(shake_out_data),
 .shake_out_valid(shake_out_valid),
 .shake_out_ready(shake_out_ready),
 .shake_busy(shake_busy),.shake_done(shake_done),
 .shake_error(shake_error));





always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE;pid<=0;declared<=0;
        salt<=0;salt_idx<=0;done<=0;error<=0;
    end else begin
        done<=0;error<=0;
        case(state)
          IDLE: if(start) begin
              pid<=profile;declared<=payload_words;
              salt<=0;salt_idx<=0;state<=CONFIG;
          end
          CONFIG: begin
              if(!cfg_valid || declared!=path_words ||
                 path_words==0)
                  state<=ABORT;
              else state<=SALT;
          end
          SALT: if(in_valid) begin
              salt[32*salt_idx +: 32]<=in_data;
              if(salt_idx==((seed_bytes>>1)-1'b1))
                  state<=LAUNCH;
              else salt_idx<=salt_idx+1'b1;
          end
          LAUNCH: state<=RUN;
          RUN: begin
              if(ch_ready && in_valid && !canonical_bit)
                  state<=ABORT;
              else if(ctrl_done) begin
                  done<=1;error<=ctrl_error;state<=IDLE;
              end
          end
          ABORT: begin
              done<=1;error<=1;state<=IDLE;
          end
          default: state<=ABORT;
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
assign bus_m_wr_valid=mem_wr_valid;
assign bus_m_wr_bank=mem_wr_bank;
assign bus_m_wr_node=mem_wr_node;
assign bus_m_wr_word=mem_wr_word;
assign bus_m_wr_data=mem_wr_data;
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
