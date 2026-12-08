// Atomic decoder for packed Verify fields:
// y, v_bar/v_G_bar and public syndrome.
// No coefficient is released before validation.

module cross_verify_unpack(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [1:0] field_kind,

    input wire [7:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output wire [8:0] out_data,
    output wire [7:0] out_index,
    output wire out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,error
);

localparam IDLE=0,RX=1,POP=2,
           CHECK=3,READ=4,EMIT=5;

reg [2:0] state;

wire valid,pg;
wire [7:0] n,k,m,pb,L,sb;
wire [3:0] vw;

cross_vector_profile u_dims(
 .profile(profile),.valid(valid),.pg(pg),
 .n(n),.k(k),.m(m),
 .v_words(),.w_words()
);

cross_sign_pack_profile u_pack(
 .profile(profile),.t(),.w(),.b(),
 .pb(pb),.L(L),.vw(vw),
 .path_len(),.proof_len(),.sig_len()
);

cross_keygen_profile u_key(
 .profile(profile),.seed_len(),.syn_len(sb),
 .dsc_sk(),.v_budget(),.w_budget(),.e_budget()
);

wire [3:0] fp_width=pg?4'd9:4'd7;

wire [10:0] vbits={3'd0,L}*{7'd0,vw};
wire [10:0] vbytes=(vbits+11'd7)>>3;

reg [7:0] count,need_bytes,received,idx;
reg [3:0] width;
reg [8:0] modulus;

reg [15:0] buf_bits;
reg [4:0] bits;
reg bad;

wire [8:0] mask=(9'd1<<width)-9'd1;
wire [8:0] coeff=buf_bits[8:0]&mask;

assign busy=state!=IDLE;
assign in_ready=state==RX;
assign out_valid=state==EMIT;
assign out_index=idx;

cross_sdp_ram #(
 .DATA_WIDTH(9),
 .ADDR_WIDTH(8),
 .DEPTH(251)
) u_coeff(
 .clk(clk),
 .wr_en(state==POP),
 .wr_addr(idx),
 .wr_data(coeff),
 .rd_en(state==READ),
 .rd_addr(idx),
 .rd_data(out_data)
);

always @(posedge clk or negedge rst_n) begin

 if(!rst_n)begin
  state<=IDLE;
  done<=0;
  error<=0;

  count<=0;
  need_bytes<=0;
  received<=0;
  idx<=0;
  width<=0;
  modulus<=0;

  buf_bits<=0;
  bits<=0;
  bad<=0;

 end else begin

  done<=0;
  error<=0;

  case(state)

   IDLE:if(start)begin

    if(!valid||field_kind==3)begin
     done<=1;
     error<=1;

    end else begin

     received<=0;
     idx<=0;
     bits<=0;
     buf_bits<=0;
     bad<=0;

     if(field_kind==1)begin

      count<=L;
      need_bytes<=vbytes[7:0];
      width<=vw;
      modulus<=pg?9'd127:9'd7;

     end else begin

      count<=field_kind==0?n:n-k;
      need_bytes<=field_kind==0?pb:sb;
      width<=fp_width;
      modulus<=pg?9'd509:9'd127;

     end

     state<=RX;
    end
   end

   RX:if(in_valid)begin

    buf_bits<=buf_bits|({8'd0,in_data}<<bits);

    bits<=bits+5'd8;
    received<=received+1'b1;

    if(bits+5'd8>=width)
     state<=POP;

    else if(received==need_bytes-1'b1)begin
     bad<=1;
     state<=CHECK;
    end
   end

   POP:begin

    if(coeff>=modulus)
     bad<=1;

    buf_bits<=buf_bits>>width;
    bits<=bits-width;

    if(idx==count-1'b1)
     state<=CHECK;

    else begin

     idx<=idx+1'b1;

     if(bits-width>=width)
      state<=POP;

     else if(received<need_bytes)
      state<=RX;

     else begin
      bad<=1;
      state<=CHECK;
     end
    end
   end

   CHECK:begin

    if(bad||buf_bits!=0||
       received!=need_bytes||
       idx!=count-1'b1)begin

     done<=1;
     error<=1;
     state<=IDLE;

    end else begin

     idx<=0;
     state<=READ;

    end
   end

   READ:state<=EMIT;

   EMIT:if(out_ready)begin

    if(idx==count-1'b1)begin
     done<=1;
     state<=IDLE;

    end else begin
     idx<=idx+1'b1;
     state<=READ;
    end
   end

   default:begin
    state<=IDLE;
    done<=1;
    error<=1;
   end

  endcase
 end
end

endmodule
