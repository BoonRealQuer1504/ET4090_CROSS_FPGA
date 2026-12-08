module cross_verify_digest_client(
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

    output wire busy,
    output reg done,error,verified,
    output reg match_cmt,match_chall2,

    // External SHAKE interface.
    output wire xof_start,xof_mode_shake256,
    output wire [17:0] xof_msg_len,
    output wire [15:0] xof_out_len,xof_dsc,

    output reg [7:0] xof_in_data,
    output reg xof_in_valid,
    input wire xof_in_ready,

    input wire [7:0] xof_out_data,
    input wire xof_out_valid,
    output wire xof_out_ready,

    input wire xof_busy,xof_done,xof_error,
    output wire xof_abort
);

// FSM states.

localparam IDLE=0,
           HDR=1,
           C1_START=2,
           C1_IN=3,
           C1_OUT=4,
           CMT_START=5,
           CMT_IN=6,
           CMT_OUT=7,
           Y_START=8,
           Y_COEFF=9,
           Y_PACK=10,
           D1_FEED=11,
           D2_OUT=12,
           ABORT=13;

reg [3:0] state;
reg [4:0] pid;
reg prior_ok;

// Existing CROSS profile parameters.

wire [9:0] t,w;
wire [7:0] n,b;
wire [15:0] budget;
wire [17:0] hash_len;

cross_sign_chall2_profile cfg(
    pid,t,w,n,b,budget,hash_len
);

wire pg=pid>=9;

wire [15:0] prime =
    pg ? 16'd509 : 16'd127;

wire [4:0] pack_width =
    pg ? 5'd9 : 5'd7;

wire [17:0] c1_len =
    {8'd0,t} * {10'd0,b};

wire [17:0] twice_b =
    {9'd0,b,1'b0};

// Digest registers.

reg [7:0] expected_cmt[0:63];
reg [7:0] expected_d2[0:63];

reg [7:0] root[0:63];
reg [7:0] d1[0:63];
reg [7:0] c1_digest[0:63];

// Counters and packing registers.

reg [1:0] field_id;

reg [7:0] idx,elem;
reg [9:0] round_idx;
reg [17:0] count;

reg [15:0] pack_buf;
reg [4:0] pack_bits;

wire pack_emit =
    (pack_bits>=8) ||
    ((elem==n) && (pack_bits!=0));

wire byte_ok=in_data[15:8]==0;

wire receiving_digest =
    state==C1_OUT ||
    state==CMT_OUT ||
    state==D2_OUT;

// External input/output handshake.

assign busy=state!=IDLE;

assign in_ready =
    state==HDR ||
    (state==C1_IN && xof_in_ready) ||
    state==Y_COEFF;

assign out_valid =
    receiving_digest && xof_out_valid;

assign out_data=xof_out_data;
assign out_index=idx;

assign out_kind =
    state==C1_OUT ? 2'd0 :
    state==CMT_OUT ? 2'd1 : 2'd2;

// SHAKE control.

assign xof_out_ready =
    receiving_digest && out_ready;

assign xof_start =
    !xof_busy &&
    (state==C1_START ||
     state==CMT_START ||
     state==Y_START);

assign xof_mode_shake256=b!=32;

assign xof_msg_len =
    state==C1_START ? c1_len :
    state==CMT_START ? twice_b :
    hash_len;

assign xof_out_len={8'd0,b};

assign xof_dsc=16'h8000;

assign xof_abort=state==ABORT;

wire [7:0] cmt_digest_idx=idx-b;

// SHAKE input multiplexer.

always @* begin

    xof_in_data=0;
    xof_in_valid=0;

    case(state)

      C1_IN: begin
          xof_in_data=in_data[7:0];
          xof_in_valid=in_valid && byte_ok;
      end

      CMT_IN: begin
          xof_in_data =
              idx<b ?
              root[idx[5:0]] :
              c1_digest[cmt_digest_idx[5:0]];

          xof_in_valid=1;
      end

      Y_PACK: begin
          xof_in_data=pack_buf[7:0];
          xof_in_valid=pack_emit;
      end

      D1_FEED: begin
          xof_in_data=d1[idx[5:0]];
          xof_in_valid=1;
      end

      default: begin end

    endcase
end

// Main control FSM.

always @(posedge clk or negedge rst_n) begin

    if(!rst_n) begin

        state<=IDLE;
        pid<=0;
        prior_ok<=0;

        field_id<=0;
        idx<=0;
        elem<=0;
        round_idx<=0;
        count<=0;

        pack_buf<=0;
        pack_bits<=0;

        done<=0;
        error<=0;
        verified<=0;

        match_cmt<=0;
        match_chall2<=0;

    end else begin

        done<=0;
        error<=0;

        if(state!=IDLE &&
           state!=ABORT &&
           xof_error)

            state<=ABORT;

        else case(state)

          IDLE: if(start) begin

              pid<=profile;
              prior_ok<=checks_ok;

              field_id<=0;
              idx<=0;
              count<=0;
              round_idx<=0;
              elem<=0;

              pack_buf<=0;
              pack_bits<=0;

              verified<=0;
              match_cmt<=0;
              match_chall2<=0;

              if(profile>=18) begin
                  done<=1;
                  error<=1;
              end else begin
                  match_cmt<=1;
                  match_chall2<=1;
                  state<=HDR;
              end
          end

          // Read the four header digests.

          HDR: if(in_valid) begin

              if(!byte_ok)
                  state<=ABORT;

              else begin

                  case(field_id)

                    0: expected_cmt[idx[5:0]]
                           <=in_data[7:0];

                    1: expected_d2[idx[5:0]]
                           <=in_data[7:0];

                    2: root[idx[5:0]]
                           <=in_data[7:0];

                    3: d1[idx[5:0]]
                           <=in_data[7:0];

                  endcase

                  if(idx==b-1'b1) begin

                      idx<=0;

                      if(field_id==3)
                          state<=C1_START;
                      else
                          field_id<=field_id+1'b1;

                  end else
                      idx<=idx+1'b1;
              end
          end

          // Hash 1: all commitment_1 values.

          C1_START: if(xof_start) begin
              count<=0;
              state<=C1_IN;
          end

          C1_IN: if(in_valid && in_ready) begin

              if(!byte_ok)
                  state<=ABORT;

              else if(count==c1_len-1'b1) begin
                  idx<=0;
                  state<=C1_OUT;
              end else
                  count<=count+1'b1;
          end

          C1_OUT: begin

              if(out_valid && out_ready) begin

                  c1_digest[idx[5:0]]
                      <=xof_out_data;

                  idx<=idx+1'b1;
              end

              if(xof_done) begin
                  idx<=0;
                  state<=CMT_START;
              end
          end

          // Hash 2: Merkle root || H(commitment_1).

          CMT_START: if(xof_start)
              state<=CMT_IN;

          CMT_IN: if(xof_in_ready) begin

              if({10'd0,idx}==twice_b-1'b1) begin
                  idx<=0;
                  state<=CMT_OUT;
              end else
                  idx<=idx+1'b1;
          end

          CMT_OUT: begin

              if(out_valid && out_ready) begin

                  match_cmt <=
                      match_cmt &&
                      (xof_out_data==
                       expected_cmt[idx[5:0]]);

                  idx<=idx+1'b1;
              end

              if(xof_done) begin
                  idx<=0;
                  state<=Y_START;
              end
          end

          // Hash 3: packed y || digest_chall1.

          Y_START: if(xof_start) begin

              round_idx<=0;
              elem<=0;

              pack_bits<=0;
              pack_buf<=0;

              state<=Y_COEFF;
          end

          Y_COEFF: if(in_valid) begin

              // Canonical finite-field range check.

              if(in_data>=prime)
                  state<=ABORT;

              else begin

                  pack_buf <=
                      pack_buf |
                      (in_data<<pack_bits);

                  pack_bits<=pack_bits+pack_width;

                  elem<=elem+1'b1;

                  state<=Y_PACK;
              end
          end

          Y_PACK: begin

              if(pack_emit) begin

                  if(xof_in_ready) begin

                      pack_buf<=pack_buf>>8;

                      pack_bits <=
                          pack_bits>=8 ?
                          pack_bits-8 : 0;
                  end

              end else if(elem==n) begin

                  // Byte-align every round.

                  pack_buf<=0;
                  pack_bits<=0;
                  elem<=0;

                  if(round_idx==t-1'b1) begin
                      idx<=0;
                      state<=D1_FEED;
                  end else begin
                      round_idx<=round_idx+1'b1;
                      state<=Y_COEFF;
                  end

              end else
                  state<=Y_COEFF;
          end

          D1_FEED: if(xof_in_ready) begin

              if(idx==b-1'b1) begin
                  idx<=0;
                  state<=D2_OUT;
              end else
                  idx<=idx+1'b1;
          end

          D2_OUT: begin

              if(out_valid && out_ready) begin

                  match_chall2 <=
                      match_chall2 &&
                      (xof_out_data==
                       expected_d2[idx[5:0]]);

                  idx<=idx+1'b1;
              end

              if(xof_done) begin

                  verified <=
                      prior_ok &&
                      match_cmt &&
                      match_chall2;

                  done<=1;
                  state<=IDLE;
              end
          end

          ABORT: begin

              match_cmt<=0;
              match_chall2<=0;
              verified<=0;

              error<=1;
              done<=1;

              state<=IDLE;
          end

          default:
              state<=ABORT;

        endcase
    end
end

endmodule
