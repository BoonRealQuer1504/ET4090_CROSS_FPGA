module cross_sign_pack(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [7:0] in_data,
    input wire in_valid,
    output reg in_ready,

    output reg [7:0] out_data,
    output reg [2:0] out_kind,
    output wire [16:0] out_index,
    output reg out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,error
);

localparam IDLE=0,MASK=1,PREFIX=2,RREQ=3,RGET=4,
           STREAM=5,VREAD=6,VEMIT=7,NEXT=8;

reg [3:0] state;

wire [9:0] ct,cw;
wire [7:0] cb,cpb,cL;
wire [3:0] cvw;
wire [15:0] cpath,cproof;
wire [16:0] clen;

cross_sign_pack_profile u_cfg(
    profile,ct,cw,cb,cpb,cL,cvw,cpath,cproof,clen
);

reg [9:0] t,w,mask_idx,weight,round_id;
reg [7:0] b,pb,L,elem;
reg [3:0] vw,pack_bits;
reg [15:0] path_len,proof_len,remaining,pack_buf;
reg [16:0] sig_len,byte_count;
reg [2:0] section;
reg response_pass,selected;

wire mask_q;

wire [10:0] next_weight=
    {1'b0,weight}+{10'd0,in_data[0]};

wire mask_we=
    state==MASK && in_valid && in_ready && in_data<=1;

cross_sdp_ram #(
    .DATA_WIDTH(1),
    .ADDR_WIDTH(10),
    .DEPTH(1024)
) u_mask(
    .clk(clk),
    .wr_en(mask_we),
    .wr_addr(mask_idx),
    .wr_data(in_data[0]),
    .rd_en(state==RREQ),
    .rd_addr(round_id),
    .rd_data(mask_q)
);

assign busy=state!=IDLE;
assign out_index=byte_count;

wire take_in=in_valid && in_ready;
wire take_out=out_valid && out_ready;

wire bad_exp=(vw==3 ? in_data>=7 : in_data>=127);

wire [4:0] bits_added=
    {1'b0,pack_bits}+{1'b0,vw};

always @* begin

    in_ready=0;
    out_valid=0;
    out_data=0;
    out_kind=0;

    case(state)

        MASK,VREAD:
            in_ready=1;

        PREFIX: begin
            in_ready=out_ready;
            out_valid=in_valid;
            out_kind=section;
            out_data=in_data;
        end

        STREAM: begin
            in_ready=selected ? out_ready:1'b1;
            out_valid=selected && in_valid;
            out_kind=response_pass ? 3'd6:3'd5;
            out_data=in_data;
        end

        VEMIT: begin
            out_valid=1;
            out_kind=7;
            out_data=pack_buf[7:0];
        end

        default: begin end

    endcase
end

always @(posedge clk or negedge rst_n) begin

    if(!rst_n) begin

        state<=IDLE;
        done<=0;
        error<=0;
        t<=0;
        w<=0;
        b<=0;
        pb<=0;
        L<=0;
        vw<=0;
        path_len<=0;
        proof_len<=0;
        sig_len<=0;
        mask_idx<=0;
        weight<=0;
        round_id<=0;
        elem<=0;
        remaining<=0;
        pack_bits<=0;
        pack_buf<=0;
        byte_count<=0;
        section<=0;
        response_pass<=0;
        selected<=0;

    end else begin

        done<=0;
        error<=0;

        if(take_out)
            byte_count<=byte_count+1'b1;

        case(state)

        IDLE: if(start) begin

            if(ct==0) begin
                error<=1;
                done<=1;
            end else begin
                t<=ct;
                w<=cw;
                b<=cb;
                pb<=cpb;
                L<=cL;
                vw<=cvw;
                path_len<=cpath;
                proof_len<=cproof;
                sig_len<=clen;

                mask_idx<=0;
                weight<=0;
                byte_count<=0;
                round_id<=0;
                response_pass<=0;
                section<=0;
                state<=MASK;
            end

        end

        // Load and validate Challenge 2.

        MASK: if(take_in) begin

            if(in_data>1 ||
               (mask_idx==t-1 && next_weight!={1'b0,w})) begin

                error<=1;
                done<=1;
                state<=IDLE;

            end else begin

                weight<=next_weight[9:0];

                if(mask_idx==t-1) begin
                    remaining<={8'd0,b};
                    state<=PREFIX;
                end else
                    mask_idx<=mask_idx+1'b1;

            end
        end

        // Salt, digest_cmt, digest_chall_2, path, proof.

        PREFIX: if(take_in) begin

            if(remaining==1) begin

                if(section==4) begin
                    round_id<=0;
                    state<=RREQ;
                end else begin

                    section<=section+1'b1;

                    case(section)
                        0,1: remaining<={8'd0,b};
                        2: remaining<=path_len;
                        3: remaining<=proof_len;
                        default: remaining<=0;
                    endcase

                end

            end else
                remaining<=remaining-1'b1;

        end

        // Synchronous challenge-mask RAM read.

        RREQ:
            state<=RGET;

        RGET: begin
            selected<=!mask_q;

            remaining<=response_pass ?
                {8'd0,pb}:{8'd0,b};

            state<=STREAM;
        end

        // Pass 0: commitment_1.
        // Pass 1: packed y.

        STREAM: if(take_in) begin

            if(remaining==1) begin

                if(response_pass) begin
                    elem<=0;
                    pack_buf<=0;
                    pack_bits<=0;
                    state<=VREAD;
                end else
                    state<=NEXT;

            end else
                remaining<=remaining-1'b1;

        end

        // Pack exponent response, 3-bit or 7-bit.

        VREAD: if(take_in) begin

            if(bad_exp) begin

                error<=1;
                done<=1;
                state<=IDLE;

            end else begin

                elem<=elem+1'b1;

                if(selected) begin

                    pack_buf<=pack_buf|
                        ({8'd0,in_data}<<pack_bits);

                    pack_bits<=bits_added[3:0];

                    if(bits_added>=8 || elem==L-1)
                        state<=VEMIT;

                end else if(elem==L-1)
                    state<=NEXT;

            end
        end

        // Emit bytes and zero-pad the final partial byte.

        VEMIT: if(take_out) begin

            pack_buf<=pack_buf>>8;

            if(pack_bits>8) begin

                pack_bits<=pack_bits-8;

                if(elem!=L)
                    state<=VREAD;

            end else begin

                pack_bits<=0;

                if(elem==L)
                    state<=NEXT;
                else
                    state<=VREAD;

            end

        end

        // Advance through rounds in increasing order.

        NEXT: begin

            if(round_id==t-1) begin

                if(response_pass) begin

                    error<=byte_count!=sig_len;
                    done<=1;
                    state<=IDLE;

                end else begin

                    response_pass<=1;
                    round_id<=0;
                    state<=RREQ;

                end

            end else begin

                round_id<=round_id+1'b1;
                state<=RREQ;

            end

        end

        default: begin
            error<=1;
            done<=1;
            state<=IDLE;
        end

        endcase
    end
end

endmodule
