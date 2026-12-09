// Hidden round (challenge_2 == 0).
// V/W are pre-expanded public matrices.
//
// Context stream:
// V || W (RSDPG only) || packed s.
//
// Round stream:
// salt || packed y || packed v_bar/v_G_bar || commitment_1.
//
// Output kind:
// 0 = y
// 1 = commitment_1
// 2 = reconstructed commitment_0

module cross_verify_round_hidden_full_client(
 input wire clk,rst_n,start,load_context,
 input wire [4:0] profile,
 input wire [9:0] round_index,
 input wire [8:0] alpha,in_data,

 input wire in_valid,
 output wire in_ready,

 output wire [1:0] out_kind,
 output wire [7:0] out_index,
 output wire [8:0] out_data,
 output wire out_valid,
 input wire out_ready,

 output wire busy,
 output reg done,error,context_valid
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
input wire bus_x_done,
input wire bus_x_error,
output wire bus_v_rst_n,
output wire bus_v_start,
output wire [2:0] bus_v_cmd,
output wire [4:0] bus_v_profile,
output wire [1:0] bus_v_field_sel,
output wire [7:0] bus_v_length,
output wire [8:0] bus_v_in_a,
output wire [8:0] bus_v_in_b,
output wire bus_v_in_valid,
output wire bus_v_out_ready,
input wire bus_v_in_ready,
input wire [8:0] bus_v_out_data,
input wire [7:0] bus_v_out_index,
input wire bus_v_out_valid,
input wire bus_v_done,
input wire bus_v_error,
input wire bus_v_v_loaded,
input wire bus_v_w_loaded);

// FSM states.

localparam IDLE=0,V_START=1,V_LOAD=2,W_START=3,W_LOAD=4,
 U_START=5,U_RUN=6,SALT=7,C1_LOAD=8,E_START=9,E_READ=10,
 E_FEED=11,E_OUT=12,Y_START=13,Y_READ=14,Y_MUL=15,
 Y_OUT=16,Y_FEED=17,S_WAIT=18,S_MUL=19,S_APPEND=20,
 S_DRAIN=21,H_START=22,H_READ=23,H_FEED=24,H_OUT=25,
 C_READ=26,C_OUT=27,ABORT=28;

reg [4:0] state,active_profile,context_profile;
reg [9:0] rid;
reg [8:0] a;

reg soft_reset;
wire dp_rst_n=rst_n&&!soft_reset;

// =====================================================
// PROFILE CONFIGURATION
// =====================================================

wire pg,cfg_valid;
wire [7:0] n,k,m,b,sb,L;
wire [3:0] vw;
wire [9:0] t;

cross_vector_profile u_dims(
 .profile(active_profile),.valid(cfg_valid),
 .pg(pg),.n(n),.k(k),.m(m),
 .v_words(),.w_words()
);

cross_keygen_profile u_key(
 .profile(active_profile),.seed_len(),
 .syn_len(sb),.dsc_sk(),
 .v_budget(),.w_budget(),.e_budget()
);

cross_sign_pack_profile u_pack(
 .profile(active_profile),.t(t),.w(),
 .b(b),.pb(),.L(L),.vw(vw),
 .path_len(),.proof_len(),.sig_len()
);

wire [10:0] vbits={3'd0,L}*{7'd0,vw};
wire [7:0] vbytes=(vbits+11'd7)>>3;

wire [8:0] salt_base={1'b0,sb}+{1'b0,vbytes};
wire [8:0] hash_len=salt_base+{1'b0,b};

wire [15:0] dsc=
 16'h8000+({6'd0,t}<<1)-16'd1+{6'd0,rid};

wire [8:0] prime=pg?9'd509:9'd127;
wire [3:0] fw=pg?4'd9:4'd7;

wire launch_valid,launch_pg;
wire [9:0] launch_t;

cross_vector_profile u_launch(
 .profile(profile),.valid(launch_valid),
 .pg(launch_pg),.n(),.k(),.m(),
 .v_words(),.w_words()
);

cross_sign_pack_profile u_lt(
 .profile(profile),.t(launch_t),.w(),
 .b(),.pb(),.L(),.vw(),
 .path_len(),.proof_len(),.sig_len()
);

// =====================================================
// LOCAL REGISTERS AND MODULAR ARITHMETIC
// =====================================================

reg [1:0] ukind;
reg [7:0] idx,raw_idx,pack_idx,hash_idx;
reg [8:0] mem_addr;

reg [15:0] pack_buf;
reg [4:0] pack_bits;
reg last_syn;

reg [8:0] hh;
reg [17:0] product;

wire [6:0] mod127;
wire [8:0] mod509;

cross_mod127 u_m127(product[13:0],mod127);
cross_mod509 u_m509(product,mod509);

wire [8:0] reduced=pg?mod509:{2'b0,mod127};

wire [9:0] sub_val=hh>=reduced?
 {1'b0,hh}-{1'b0,reduced}:
 {1'b0,hh}+{1'b0,prime}-{1'b0,reduced};

// =====================================================
// CANONICAL UNPACK
// =====================================================

wire u_ir,u_ov,u_done,u_error;
wire [8:0] u_data;
wire [7:0] u_idx;

cross_verify_unpack u_unpack(
 .clk(clk),
 .rst_n(dp_rst_n),
 .start(state==U_START),
 .profile(active_profile),
 .field_kind(ukind),

 .in_data(in_data[7:0]),
 .in_valid(state==U_RUN&&in_valid),
 .in_ready(u_ir),

 .out_data(u_data),
 .out_index(u_idx),
 .out_valid(u_ov),
 .out_ready(state==U_RUN),

 .busy(),
 .done(u_done),
 .error(u_error)
);

// =====================================================
// REUSED VECTOR ENGINE
// =====================================================

wire v_ir,v_ov,v_done,v_error,v_loaded,w_loaded;
wire [8:0] v_data,e_q,y_q,s_q;
wire [7:0] v_idx;

wire [1:0] af,ao;
wire [8:0] aa,ab,ar;
wire av;

wire vm_load=state==V_LOAD||state==W_LOAD;

wire [2:0] v_cmd=
 (state==V_START||state==V_LOAD)?3'd0:
 (state==W_START||state==W_LOAD)?3'd1:
 (state==E_START||state==E_READ||
  state==E_FEED||state==E_OUT)?3'd3:
 3'd2;





// =====================================================
// VECTOR RAM
// =====================================================

wire unpack_out=state==U_RUN&&u_ov;

cross_sdp_ram #(
 .DATA_WIDTH(9),
 .ADDR_WIDTH(8),
 .DEPTH(251)
) u_y(
 .clk(clk),
 .wr_en(unpack_out&&ukind==0),
 .wr_addr(u_idx),
 .wr_data(u_data),
 .rd_en(state==Y_READ),
 .rd_addr(idx),
 .rd_data(y_q)
);

cross_sdp_ram #(
 .DATA_WIDTH(9),
 .ADDR_WIDTH(8),
 .DEPTH(251)
) u_e(
 .clk(clk),
 .wr_en((unpack_out&&ukind==1)||
        (state==E_OUT&&v_ov)),
 .wr_addr(state==E_OUT?v_idx:u_idx),
 .wr_data(state==E_OUT?v_data:u_data),
 .rd_en(state==E_READ||state==Y_READ),
 .rd_addr(idx),
 .rd_data(e_q)
);

cross_sdp_ram #(
 .DATA_WIDTH(9),
 .ADDR_WIDTH(8),
 .DEPTH(101)
) u_s(
 .clk(clk),
 .wr_en(unpack_out&&ukind==2),
 .wr_addr(u_idx),
 .wr_data(u_data),
 .rd_en(state==S_WAIT&&v_ov),
 .rd_addr(v_idx),
 .rd_data(s_q)
);

wire [8:0] exp_val;

cross_exp_lut u_exp(
 .pg(pg),
 .exponent(e_q[6:0]),
 .value(exp_val)
);

// =====================================================
// HASH PAYLOAD RAM
//
// packed s' || packed restricted response || salt || c1
//
// c1 is stored but excluded from the SHAKE input.
// =====================================================

wire payload_in=
 (state==SALT||state==C1_LOAD)&&in_valid;

wire raw_v_in=
 state==U_RUN&&ukind==1&&u_ir&&in_valid;

wire pack_emit=
 state==S_DRAIN&&
 (pack_bits>=8||(last_syn&&pack_bits!=0));

wire [8:0] wr_addr=
 pack_emit?{1'b0,pack_idx}:
 raw_v_in?({1'b0,sb}+{1'b0,raw_idx}):
 state==SALT?(salt_base+{1'b0,idx}):
 (hash_len+{1'b0,idx});

wire [7:0] payload_q;

cross_sdp_ram #(
 .DATA_WIDTH(8),
 .ADDR_WIDTH(9),
 .DEPTH(320)
) u_payload(
 .clk(clk),
 .wr_en(pack_emit||raw_v_in||payload_in),
 .wr_addr(wr_addr),
 .wr_data(pack_emit?pack_buf[7:0]:in_data[7:0]),
 .rd_en(state==H_READ||state==C_READ),
 .rd_addr(mem_addr),
 .rd_data(payload_q)
);

// =====================================================
// SHAKE CORE
// =====================================================

wire h_ir,h_ov,h_done,h_error;
wire [7:0] h_data;



// =====================================================
// TOP-LEVEL INTERFACE
// =====================================================

assign busy=state!=IDLE;

assign in_ready=
 (vm_load&&v_ir)||
 (state==U_RUN&&u_ir)||
 state==SALT||
 state==C1_LOAD;

assign out_valid=
 state==Y_OUT||
 state==C_OUT||
 (state==H_OUT&&h_ov);

assign out_kind=
 state==H_OUT?2'd2:
 state==C_OUT?2'd1:
 2'd0;

assign out_index=
 state==H_OUT?hash_idx:idx;

assign out_data=
 state==H_OUT?{1'b0,h_data}:
 state==C_OUT?{1'b0,payload_q}:
 y_q;

// =====================================================
// MAIN FSM
// =====================================================

always @(posedge clk or negedge rst_n) begin

 if(!rst_n)begin

  state<=IDLE;
  active_profile<=0;
  context_profile<=0;

  rid<=0;
  a<=0;

  soft_reset<=0;
  context_valid<=0;
  done<=0;
  error<=0;

  ukind<=0;
  idx<=0;
  raw_idx<=0;
  pack_idx<=0;
  hash_idx<=0;
  mem_addr<=0;

  pack_buf<=0;
  pack_bits<=0;
  last_syn<=0;

  hh<=0;
  product<=0;

 end else begin

  done<=0;
  error<=0;
  soft_reset<=0;

  if(state!=IDLE&&state!=ABORT&&(
     u_error||v_error||h_error||
     (in_ready&&in_valid&&!vm_load&&in_data[8])))begin

   state<=ABORT;
   soft_reset<=1;
   context_valid<=0;

  end else case(state)

   // Validate operation header.

   IDLE:if(start)begin

    if(!launch_valid||(!load_context&&(
       !context_valid||context_profile!=profile||
       round_index>=launch_t||alpha==0||
       alpha>=(launch_pg?9'd509:9'd127))))begin

     done<=1;
     error<=1;

    end else begin

     active_profile<=profile;
     rid<=round_index;
     a<=alpha;
     idx<=0;

     if(load_context)begin
      context_valid<=0;
      state<=V_START;
     end else state<=SALT;

    end
   end

   // Load public V matrix.

   V_START:state<=V_LOAD;

   V_LOAD:if(v_done)begin

    if(pg)state<=W_START;

    else begin
     ukind<=2;
     state<=U_START;
    end

   end

   // Load public W matrix for RSDPG.

   W_START:state<=W_LOAD;

   W_LOAD:if(v_done)begin
    ukind<=2;
    state<=U_START;
   end

   // Atomic unpack of syndrome, y or restricted response.

   U_START:begin
    raw_idx<=0;
    state<=U_RUN;
   end

   U_RUN:begin

    if(raw_v_in)
     raw_idx<=raw_idx+1'b1;

    if(u_done)begin

     idx<=0;

     case(ukind)

      2:begin

       context_profile<=active_profile;
       context_valid<=1;
       state<=IDLE;
       done<=1;

      end

      0:begin
       ukind<=1;
       state<=U_START;
      end

      1:state<=C1_LOAD;

      default:begin
       state<=ABORT;
       soft_reset<=1;
       context_valid<=0;
      end

     endcase
    end
   end

   // Store salt.

   SALT:if(in_valid)begin

    if(idx==b-1'b1)begin
     ukind<=0;
     state<=U_START;
    end

    else idx<=idx+1'b1;

   end

   // Store commitment_1 supplied by the signature.

   C1_LOAD:if(in_valid)begin

    if(idx==b-1'b1)begin
     idx<=0;
     state<=pg?E_START:Y_START;
    end

    else idx<=idx+1'b1;

   end

   // RSDPG restricted response expansion.

   E_START:state<=E_READ;
   E_READ:state<=E_FEED;

   E_FEED:if(v_ir)begin

    if(idx==L-1'b1)
     state<=E_OUT;

    else begin
     idx<=idx+1'b1;
     state<=E_READ;
    end

   end

   E_OUT:if(v_done)begin
    idx<=0;
    state<=Y_START;
   end

   // Compute y' = g^v_bar * y mod p.
   // Emit original y and feed y' to syndrome engine.

   Y_START:state<=Y_READ;
   Y_READ:state<=Y_MUL;

   Y_MUL:begin
    product<=y_q*exp_val;
    state<=Y_OUT;
   end

   Y_OUT:if(out_ready)
    state<=Y_FEED;

   Y_FEED:if(v_ir)begin

    if(idx==n-1'b1)begin

     pack_idx<=0;
     pack_buf<=0;
     pack_bits<=0;

     state<=S_WAIT;

    end else begin

     idx<=idx+1'b1;
     state<=Y_READ;

    end
   end

   // Compute s' = H*y' - alpha*s mod p.

   S_WAIT:if(v_ov)begin

    hh<=v_data;
    last_syn<=v_idx==n-k-1'b1;
    state<=S_MUL;

   end

   S_MUL:begin
    product<=a*s_q;
    state<=S_APPEND;
   end

   // Append 7-bit or 9-bit syndrome coefficient.

   S_APPEND:begin

    pack_buf<=pack_buf|
       ({7'd0,sub_val[8:0]}<<pack_bits);

    pack_bits<=pack_bits+fw;
    state<=S_DRAIN;

   end

   // Flush complete bytes and final zero padding.

   S_DRAIN:begin

    if(pack_emit)begin

     pack_buf<=pack_buf>>8;
     pack_bits<=pack_bits>=8?
                pack_bits-5'd8:5'd0;

     pack_idx<=pack_idx+1'b1;

    end else if(last_syn)begin

     if(pack_idx!=sb)begin
      state<=ABORT;
      soft_reset<=1;
      context_valid<=0;
     end else begin
      mem_addr<=0;
      hash_idx<=0;
      state<=H_START;
     end

    end else state<=S_WAIT;

   end

   // SHAKE absorbs packed syndrome || packed v || salt.

   H_START:state<=H_READ;
   H_READ:state<=H_FEED;

   H_FEED:if(h_ir)begin

    mem_addr<=mem_addr+1'b1;

    if(mem_addr==hash_len-1'b1)
     state<=H_OUT;

    else state<=H_READ;

   end

   // Output reconstructed commitment_0.

   H_OUT:begin

    if(h_ov&&out_ready)
     hash_idx<=hash_idx+1'b1;

    if(h_done)begin

     idx<=0;
     mem_addr<=hash_len;
     state<=C_READ;

    end

   end

   // Output supplied commitment_1.

   C_READ:state<=C_OUT;

   C_OUT:if(out_ready)begin

    if(idx==b-1'b1)begin

     done<=1;
     state<=IDLE;

    end else begin

     idx<=idx+1'b1;
     mem_addr<=mem_addr+1'b1;
     state<=C_READ;

    end

   end

   ABORT:begin
    done<=1;
    error<=1;
    state<=IDLE;
   end

   default:begin
    state<=ABORT;
    soft_reset<=1;
    context_valid<=0;
   end

  endcase
 end
end


assign bus_x_rst_n=dp_rst_n;
assign bus_x_start=state==H_START;
assign bus_x_mode_shake256=b!=32;
wire [15:0] compat_bus_x_msg_len = {7'd0,hash_len};
assign bus_x_msg_len={2'b0,compat_bus_x_msg_len};
assign bus_x_out_len={8'd0,b};
assign bus_x_dsc=dsc;
assign bus_x_in_data=payload_q;
assign bus_x_in_valid=state==H_FEED;
assign bus_x_out_ready=state==H_OUT&&out_ready;
assign h_ir=bus_x_in_ready;
assign h_data=bus_x_out_data;
assign h_ov=bus_x_out_valid;
assign h_done=bus_x_done;
assign h_error=bus_x_error;
assign bus_v_rst_n=dp_rst_n;
assign bus_v_start=state==V_START||state==W_START||
        state==E_START||state==Y_START;
assign bus_v_cmd=v_cmd;
assign bus_v_profile=active_profile;
assign bus_v_field_sel=2'd0;
assign bus_v_length=n;
assign bus_v_in_a=vm_load?in_data:state==E_FEED?e_q:reduced;
assign bus_v_in_b=9'd0;
assign bus_v_in_valid=(vm_load&&in_valid)||
           state==E_FEED||state==Y_FEED;
assign bus_v_out_ready=state==E_OUT||state==S_WAIT;
assign v_ir=bus_v_in_ready;
assign v_data=bus_v_out_data;
assign v_idx=bus_v_out_index;
assign v_ov=bus_v_out_valid;
assign v_done=bus_v_done;
assign v_error=bus_v_error;
assign v_loaded=bus_v_v_loaded;
assign w_loaded=bus_v_w_loaded;
endmodule
