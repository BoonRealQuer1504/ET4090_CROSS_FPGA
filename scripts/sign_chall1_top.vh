module cross_sign_chall1(
    input wire clk,rst_n,start,
    input wire [4:0] profile,
    input wire [15:0] message_len,
    input wire [31:0] in_data,
    input wire in_valid,
    output wire in_ready,
    output reg [2:0] out_kind,
    output reg [15:0] out_index,
    output reg [31:0] out_data,
    output reg out_valid,
    input wire out_ready,
    output wire busy,
    output reg done,error
);

localparam IDLE=0,
           M_START=1,
           M_RUN=2,
           H_START=3,
           H_RUN=4,
           SALT_LOAD=5,
           S_START=6,
           S_RUN=7,
           DRAIN=8,
           ABORT=9;

reg [3:0] state;
reg [1:0] phase;
reg [4:0] active_profile;
reg [15:0] active_message_len;
reg [15:0] feed_idx,out_count;
reg soft_reset;

wire dp_rst_n=rst_n && !soft_reset;
wire [15:0] t,budget,cmt_bytes;
wire [7:0] b;
wire [1:0] fp;

cross_sign_chall1_profile u_profile(
    .profile(active_profile),
    .rounds(t),
    .digest_bytes(b),
    .field_sel(fp),
    .budget(budget),
    .cmt_bytes(cmt_bytes)
);

wire [15:0] b16={8'd0,b};
wire [15:0] twice_b=b16+b16;
wire [15:0] triple_b=twice_b+b16;
wire [15:0] challenge_dsc=t+t+t-16'd1;

// Digest storage
reg [31:0] root_words[0:15];

reg [7:0] digest1[0:63];
reg [7:0] digest_cmt[0:63];
reg [7:0] digest_msg[0:63];
reg [7:0] digest_chall1[0:63];
reg [7:0] salt[0:63];

wire [31:0] root_word=root_words[feed_idx[5:2]];
wire [7:0] root_byte=root_word >> {feed_idx[1:0],3'b000};

wire [5:0] rel1=feed_idx[5:0]-b[5:0];
wire [5:0] rel2=feed_idx[5:0]-twice_b[5:0];

// Resource ownership
wire locked,tree_locked;
wire [1:0] resource_owner,tree_resource_owner;
wire [3:0] accepted_start,rejected_start;

wire [1:0] request_owner=
    (state==M_START || state==M_RUN)?2'd2:
    (state==H_START || state==H_RUN)?2'd3:
    2'd0;

// Merkle client
wire merkle_start=
    state==M_START && !locked && !tree_locked;

wire merkle_in_ready;
wire merkle_out_valid;
wire merkle_busy,merkle_done,merkle_error;
wire [31:0] merkle_out_data;
wire [3:0] merkle_out_word;

wire merkle_in_valid=state==M_RUN && in_valid;
wire merkle_out_ready=state==M_RUN && out_ready;

// Raw SHAKE client
wire [15:0] raw_msg_len=
    phase==0 ? cmt_bytes:
    phase==1 ? twice_b:
    phase==2 ? active_message_len:
               triple_b;

wire raw_external=phase==0 || phase==2;
wire raw_start=state==H_START && !locked;

wire raw_in_ready,raw_out_valid;
wire raw_busy,raw_done,raw_error;
wire [7:0] raw_out_data;

wire raw_in_valid=
    state==H_RUN && feed_idx<raw_msg_len &&
    (!raw_external || in_valid);

wire [7:0] raw_in_data=
    raw_external ? in_data[7:0]:
    phase==1 ? (
        feed_idx<b16 ? root_byte:digest1[rel1]
    ):
    feed_idx<b16 ? digest_msg[feed_idx[5:0]]:
    feed_idx<twice_b ? digest_cmt[rel1]:
    salt[rel2];

wire raw_out_ready=state==H_RUN && out_ready;

// Challenge 1 sampler
wire sample_start=state==S_START && !locked;

wire sample_in_ready,sample_valid,sample_segment;
wire sample_busy,sample_done,sample_error;
wire [8:0] sample_data;

wire sample_in_valid=state==S_RUN && feed_idx<b16;
wire [7:0] sample_in_data=digest_chall1[feed_idx[5:0]];
wire sample_ready=state==S_RUN && out_ready;

assign busy=state!=IDLE;

assign in_ready=
    state==M_RUN ? merkle_in_ready:
    state==H_RUN && raw_external &&
        feed_idx<raw_msg_len ? raw_in_ready:
    state==SALT_LOAD;

// Output multiplexer
always @* begin
    out_kind=0;
    out_index=0;
    out_data=0;
    out_valid=0;

    case(state)
        M_RUN: begin
            out_kind=0;
            out_index={12'd0,merkle_out_word};
            out_data=merkle_out_data;
            out_valid=merkle_out_valid;
        end

        H_RUN: begin
            out_kind={1'b0,phase}+3'd1;
            out_index=out_count;
            out_data={24'd0,raw_out_data};
            out_valid=raw_out_valid;
        end

        S_RUN: begin
            out_kind=5;
            out_index=out_count;
            out_data={23'd0,sample_data};
            out_valid=sample_valid;
        end

        default: begin end
    endcase
end

// Digest buffer updates only on accepted transfers
always @(posedge clk) begin
    if(dp_rst_n) begin
        if(state==M_RUN &&
           merkle_out_valid && merkle_out_ready)
            root_words[merkle_out_word]<=merkle_out_data;

        if(state==H_RUN &&
           raw_out_valid && raw_out_ready) begin
            case(phase)
                0: digest1[out_count[5:0]]<=raw_out_data;
                1: digest_cmt[out_count[5:0]]<=raw_out_data;
                2: digest_msg[out_count[5:0]]<=raw_out_data;
                3: digest_chall1[out_count[5:0]]<=raw_out_data;
            endcase
        end

        if(state==SALT_LOAD && in_valid && in_ready)
            salt[feed_idx[5:0]]<=in_data[7:0];
    end
end

// Main FSM
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE;
        phase<=0;
        active_profile<=0;
        active_message_len<=0;
        feed_idx<=0;
        out_count<=0;
        done<=0;
        error<=0;
        soft_reset<=0;
    end else begin
        done<=0;
        error<=0;
        soft_reset<=0;

        case(state)

        IDLE: if(start) begin
            if(profile>=18 ||
               message_len>16'd65533) begin
                done<=1;
                error<=1;
            end else begin
                active_profile<=profile;
                active_message_len<=message_len;
                phase<=0;
                feed_idx<=0;
                out_count<=0;
                state<=M_START;
            end
        end

        M_START: if(merkle_start)
            state<=M_RUN;

        M_RUN: begin
            if(merkle_out_valid && merkle_out_ready)
                out_count<=out_count+1'b1;

            if(merkle_error) begin
                state<=ABORT;
                soft_reset<=1;
            end else if(merkle_done) begin
                if(out_count!=(b16>>2)) begin
                    state<=ABORT;
                    soft_reset<=1;
                end else begin
                    phase<=0;
                    feed_idx<=0;
                    out_count<=0;
                    state<=H_START;
                end
            end
        end

        H_START: if(raw_start)
            state<=H_RUN;

        H_RUN: begin
            if(raw_in_valid && raw_in_ready)
                feed_idx<=feed_idx+1'b1;

            if(raw_out_valid && raw_out_ready)
                out_count<=out_count+1'b1;

            if(raw_error) begin
                state<=ABORT;
                soft_reset<=1;
            end else if(raw_done) begin
                if(out_count!=b16 ||
                   feed_idx!=raw_msg_len) begin
                    state<=ABORT;
                    soft_reset<=1;
                end else begin
                    feed_idx<=0;
                    out_count<=0;

                    case(phase)
                    0,1: begin
                        phase<=phase+1'b1;
                        state<=H_START;
                    end

                    2: begin
                        phase<=3;
                        state<=SALT_LOAD;
                    end

                    3: state<=S_START;
                    endcase
                end
            end
        end

        SALT_LOAD: if(in_valid && in_ready) begin
            if(feed_idx==b16-1'b1) begin
                feed_idx<=0;
                state<=H_START;
            end else
                feed_idx<=feed_idx+1'b1;
        end

        S_START: if(sample_start)
            state<=S_RUN;

        S_RUN: begin
            if(sample_in_valid && sample_in_ready)
                feed_idx<=feed_idx+1'b1;

            if(sample_valid && sample_ready)
                out_count<=out_count+1'b1;

            if(sample_error) begin
                state<=ABORT;
                soft_reset<=1;
            end else if(sample_done) begin
                if(out_count!=t || feed_idx!=b16) begin
                    state<=ABORT;
                    soft_reset<=1;
                end else
                    state<=DRAIN;
            end
        end

        DRAIN: if(!locked) begin
            done<=1;
            state<=IDLE;
        end

        ABORT: begin
            done<=1;
            error<=1;
            state<=IDLE;
        end

        default: begin
            state<=ABORT;
            soft_reset<=1;
        end

        endcase
    end
end
