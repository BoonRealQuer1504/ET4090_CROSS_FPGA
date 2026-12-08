module cross_verify_parse(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] pk_len,message_len,
    input wire [16:0] signature_len,
    input wire [7:0] in_data,
    input wire in_valid,in_last,
    output wire in_ready,
    output wire [7:0] out_data,
    output wire [3:0] out_kind,
    output wire [15:0] out_index,
    output wire [9:0] out_response,
    output wire out_valid,out_last,
    input wire out_ready,
    output reg busy,done,error
);

localparam PK_SEED=4'd0,
           PK_SYN=4'd1,
           MSG=4'd2,
           SALT=4'd3,
           DIGEST_CMT=4'd4,
           DIGEST_C2=4'd5,
           PATH=4'd6,
           PROOF=4'd7,
           RESP_CMT=4'd8,
           RESP_Y=4'd9,
           RESP_V=4'd10;

wire [9:0] ct,cw;
wire [7:0] cb,cpb,cL,cseed,csyn;
wire [3:0] cvw;
wire [15:0] cpath,cproof;
wire [16:0] csig;

cross_sign_pack_profile u_pack(
    .profile(profile),
    .t(ct),
    .w(cw),
    .b(cb),
    .pb(cpb),
    .L(cL),
    .vw(cvw),
    .path_len(cpath),
    .proof_len(cproof),
    .sig_len(csig)
);

cross_keygen_profile u_key(
    .profile(profile),
    .seed_len(cseed),
    .syn_len(csyn),
    .dsc_sk(),
    .v_budget(),
    .w_budget(),
    .e_budget()
);

wire [15:0] cpk={8'd0,cseed}+{8'd0,csyn};

wire [11:0] clen={4'd0,cL};

wire [11:0] vbits=
    (cvw==4'd3) ?
    (clen<<1)+clen :
    (clen<<3)-clen;

wire [11:0] vrounded=vbits+12'd7;
wire [15:0] cvp={7'd0,vrounded[11:3]};

reg [3:0] field;

reg [15:0] index,remaining,mlen;
reg [15:0] path_len,proof_len,vp;

reg [7:0] b,pb,syn_len;
reg [9:0] nr,response_id;

wire field_end=(remaining==16'd1);

wire final_byte=
    (field==RESP_V) &&
    field_end &&
    (response_id==nr-10'd1);

wire bad_last=(in_last!=final_byte);

assign in_ready=
    busy && (out_ready || (in_valid && bad_last));

assign out_valid=
    busy && in_valid && !bad_last;

assign out_last=final_byte && out_valid;
assign out_data=in_data;
assign out_kind=field;
assign out_index=index;

assign out_response=
    (field>=RESP_CMT)?response_id:10'd0;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        busy<=0;
        done<=0;
        error<=0;

        field<=PK_SEED;
        index<=0;
        remaining<=0;

        mlen<=0;
        path_len<=0;
        proof_len<=0;
        vp<=0;

        b<=0;
        pb<=0;
        syn_len<=0;
        nr<=0;
        response_id<=0;

    end else begin

        done<=0;
        error<=0;

        if(!busy) begin

            if(start) begin

                if(ct==0 ||
                   cpk!=pk_len ||
                   csig!=signature_len ||
                   message_len>16'd65533) begin

                    done<=1;
                    error<=1;

                end else begin

                    busy<=1;
                    field<=PK_SEED;
                    index<=0;

                    remaining<={8'd0,cseed};
                    syn_len<=csyn;

                    mlen<=message_len;
                    b<=cb;
                    pb<=cpb;

                    path_len<=cpath;
                    proof_len<=cproof;
                    vp<=cvp;

                    nr<=ct-cw;
                    response_id<=0;
                end
            end

        end else if(in_valid && in_ready) begin

            if(bad_last) begin

                busy<=0;
                done<=1;
                error<=1;

            end else if(!field_end) begin

                remaining<=remaining-16'd1;
                index<=index+16'd1;

            end else begin

                index<=0;

                case(field)

                    PK_SEED: begin
                        field<=PK_SYN;
                        remaining<={8'd0,syn_len};
                    end

                    PK_SYN: begin
                        if(mlen==0) begin
                            field<=SALT;
                            remaining<={8'd0,b};
                        end else begin
                            field<=MSG;
                            remaining<=mlen;
                        end
                    end

                    MSG: begin
                        field<=SALT;
                        remaining<={8'd0,b};
                    end

                    SALT: begin
                        field<=DIGEST_CMT;
                        remaining<={8'd0,b};
                    end

                    DIGEST_CMT: begin
                        field<=DIGEST_C2;
                        remaining<={8'd0,b};
                    end

                    DIGEST_C2: begin
                        field<=PATH;
                        remaining<=path_len;
                    end

                    PATH: begin
                        field<=PROOF;
                        remaining<=proof_len;
                    end

                    PROOF: begin
                        field<=RESP_CMT;
                        remaining<={8'd0,b};
                        response_id<=0;
                    end

                    RESP_CMT: begin
                        if(response_id==nr-10'd1) begin
                            field<=RESP_Y;
                            remaining<={8'd0,pb};
                            response_id<=0;
                        end else begin
                            remaining<={8'd0,b};
                            response_id<=response_id+10'd1;
                        end
                    end

                    RESP_Y: begin
                        field<=RESP_V;
                        remaining<=vp;
                    end

                    RESP_V: begin
                        if(final_byte) begin
                            busy<=0;
                            done<=1;
                        end else begin
                            field<=RESP_Y;
                            remaining<={8'd0,pb};
                            response_id<=response_id+10'd1;
                        end
                    end

                    default: begin
                        busy<=0;
                        done<=1;
                        error<=1;
                    end

                endcase
            end
        end
    end
end

endmodule
