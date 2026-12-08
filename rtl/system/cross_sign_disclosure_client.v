module cross_sign_disclosure_client (
    input wire clk,rst_n,start,
    input wire [4:0] profile,

    input wire [31:0] in_data,
    input wire in_valid,
    output wire in_ready,

    output wire out_kind,
    output wire [15:0] out_index,
    output wire [31:0] out_data,
    output wire out_valid,
    input wire out_ready,

    output wire busy,
    output reg done,error
,
output wire  bus_rst_n,
output wire [1:0] bus_request_owner,
input wire  bus_locked,
output wire [1:0] bus_tree_request_owner,
input wire [1:0] bus_tree_resource_owner,
output wire  bus_seed_start,
output wire [4:0] bus_seed_profile,
output wire [7:0] bus_seed_in_data,
output wire  bus_seed_in_valid,
input wire  bus_seed_in_ready,
input wire [31:0] bus_seed_out_data,
input wire [9:0] bus_seed_out_leaf,
input wire [3:0] bus_seed_out_word,
input wire  bus_seed_out_valid,
output wire  bus_seed_out_ready,
input wire  bus_seed_busy,
input wire  bus_seed_done,
input wire  bus_seed_error,
output wire  bus_merkle_start,
output wire [4:0] bus_merkle_profile,
output wire [31:0] bus_merkle_in_data,
output wire  bus_merkle_in_valid,
input wire  bus_merkle_in_ready,
input wire [31:0] bus_merkle_out_data,
input wire [3:0] bus_merkle_out_word,
input wire  bus_merkle_out_valid,
output wire  bus_merkle_out_ready,
input wire  bus_merkle_busy,
input wire  bus_merkle_done,
input wire  bus_merkle_error,
output wire  bus_disclosure_start,
output wire [1:0] bus_disclosure_op,
output wire [4:0] bus_disclosure_profile,
output wire [511:0] bus_disclosure_salt,
output wire [15:0] bus_disclosure_payload_words,
output wire  bus_disclosure_challenge_bit,
output wire  bus_disclosure_challenge_valid,
input wire  bus_disclosure_challenge_ready,
output wire [31:0] bus_disclosure_in_data,
output wire  bus_disclosure_in_valid,
input wire [31:0] bus_disclosure_out_data,
input wire  bus_disclosure_out_valid,
output wire  bus_disclosure_out_ready,
input wire [10:0] bus_disclosure_out_node,
input wire [3:0] bus_disclosure_out_word,
input wire  bus_disclosure_busy,
input wire  bus_disclosure_done,
input wire  bus_disclosure_error,
input wire [10:0] bus_disclosure_published_count);

localparam IDLE=0,CONFIG=1,CH_LOAD=2,
    S_START=3,S_RUN=4,M_START=5,M_RUN=6,
    D_START=7,D_READ=8,D_FEED=9,D_EMIT=10,
    DRAIN=11,ABORT=12;

reg [3:0] state;
reg [4:0] active_profile;
reg soft_reset,proof_phase;

wire dp_rst_n=rst_n && !soft_reset;

wire cfg_valid;
wire [10:0] t,w,cap;
wire [5:0] s;
wire [15:0] path_words,proof_words;

cross_disclosure_layout u_cfg (
    .profile(active_profile),
    .node_index(11'd0),
    .round_index(11'd0),
    .cfg_valid(cfg_valid),
    .cfg_fast(),
    .cfg_t(t),
    .cfg_nodes(),
    .cfg_weight(w),
    .cfg_slots(cap),
    .cfg_seed_bytes(s),
    .cfg_seed_payload(path_words),
    .cfg_hash_payload(proof_words),
    .leaf_addr(),
    .father_addr(),
    .first_child(),
    .has_child(),
    .fast_parent(),
    .fast_child(),
    .fast_msg_len()
);

reg [9:0] challenge_idx;
reg [10:0] weight_count;
reg [15:0] feed_idx,out_count;
reg [5:0] salt_idx;
reg [511:0] salt;

reg [10:0] path_count,proof_count;
reg [13:0] seed_words_seen;
reg [4:0] root_words_seen;

wire [15:0] s16={10'd0,s};

wire [15:0] seed_input_len=s16+(s16<<1);
wire [15:0] expected_seed_words={5'd0,t}*(s16>>2);
wire [15:0] expected_cmt_words=expected_seed_words<<1;

// Challenge RAM: synchronous read, no memory reset.
reg mask[0:1023];
reg mask_bit;

always @(posedge clk) begin
    if(dp_rst_n && state==CH_LOAD && in_valid && in_ready)
        mask[challenge_idx]<=in_data[0];

    if(state==D_READ)
        mask_bit<=mask[challenge_idx];
end

wire locked;
wire [1:0] resource_owner;

wire [1:0] request_owner=
    (state==S_START || state==S_RUN)?2'd0:
    (state==M_START || state==M_RUN)?2'd1:
    (state>=D_START && state<=D_EMIT)?2'd2:2'd3;

wire seed_start=state==S_START && !locked;
wire merkle_start=state==M_START && !locked;
wire disclosure_start=state==D_START && !locked;

// Seed Tree signals.
wire seed_in_ready,seed_out_valid;
wire seed_busy,seed_done,seed_error;
wire [31:0] seed_out_data;
wire [9:0] seed_out_leaf;
wire [3:0] seed_out_word;

wire seed_in_valid=state==S_RUN && in_valid;
wire seed_out_ready=state==S_RUN;

// Merkle Tree signals.
wire merkle_in_ready,merkle_out_valid;
wire merkle_busy,merkle_done,merkle_error;
wire [31:0] merkle_out_data;
wire [3:0] merkle_out_word;

wire merkle_in_valid=state==M_RUN && in_valid;
wire merkle_out_ready=state==M_RUN;

// Disclosure signals.
wire [1:0] disclosure_op=proof_phase?2'd2:2'd0;

wire disclosure_challenge_valid=state==D_FEED;
wire disclosure_challenge_ready;

wire disclosure_out_valid,disclosure_busy;
wire disclosure_done,disclosure_error;

wire [31:0] disclosure_out_data;
wire [10:0] disclosure_out_node;
wire [10:0] disclosure_published_count;
wire [3:0] disclosure_out_word;

wire disclosure_out_ready=state==D_EMIT && out_ready;

// Shared SHAKE signals.
wire xof_start,xof_mode_shake256;
wire xof_in_valid,xof_in_ready;
wire xof_out_valid,xof_out_ready;
wire xof_busy,xof_done,xof_error;

wire [15:0] xof_msg_len,xof_out_len,xof_dsc;
wire [7:0] xof_in_data,xof_out_data;

assign busy=state!=IDLE;

assign in_ready=dp_rst_n && (
    state==CH_LOAD ||
    (state==S_RUN && seed_in_ready) ||
    (state==M_RUN && merkle_in_ready)
);

assign out_valid=dp_rst_n &&
                 state==D_EMIT &&
                 disclosure_out_valid;

assign out_kind=proof_phase;
assign out_index=out_count;
assign out_data=out_valid?disclosure_out_data:32'd0;

task abort_transaction;
    begin
        state<=ABORT;
        soft_reset<=1;
    end
endtask

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state<=IDLE;
        active_profile<=0;
        soft_reset<=0;
        proof_phase<=0;
        challenge_idx<=0;
        weight_count<=0;
        feed_idx<=0;
        out_count<=0;
        salt_idx<=0;
        salt<=0;
        seed_words_seen<=0;
        root_words_seen<=0;
        path_count<=0;
        proof_count<=0;
        done<=0;
        error<=0;

    end else begin
        done<=0;
        error<=0;
        soft_reset<=0;

        case(state)

        IDLE: if(start) begin
            active_profile<=profile;
            challenge_idx<=0;
            weight_count<=0;
            feed_idx<=0;
            out_count<=0;
            salt_idx<=0;
            salt<=0;
            seed_words_seen<=0;
            root_words_seen<=0;
            proof_phase<=0;
            path_count<=0;
            proof_count<=0;
            state<=CONFIG;
        end

        CONFIG: begin
            if(!cfg_valid)
                abort_transaction();
            else
                state<=CH_LOAD;
        end

        CH_LOAD: if(in_valid && in_ready) begin
            if(in_data>1) begin
                abort_transaction();
            end else begin
                weight_count<=weight_count+in_data[0];

                if(challenge_idx==t-1'b1) begin
                    if(weight_count+in_data[0]!=w)
                        abort_transaction();
                    else
                        state<=S_START;
                end else begin
                    challenge_idx<=challenge_idx+1'b1;
                end
            end
        end

        S_START:
            if(seed_start)
                state<=S_RUN;

        S_RUN: begin
            if(seed_in_valid && seed_in_ready) begin
                feed_idx<=feed_idx+1'b1;

                if(feed_idx>=s16) begin
                    salt[8*salt_idx+:8]<=in_data[7:0];
                    salt_idx<=salt_idx+1'b1;
                end
            end

            if(seed_out_valid && seed_out_ready)
                seed_words_seen<=seed_words_seen+1'b1;

            if(seed_error ||
                (seed_in_valid && seed_in_ready &&
                 in_data[31:8]!=0)) begin

                abort_transaction();

            end else if(seed_done) begin

                if(feed_idx!=seed_input_len ||
                   seed_words_seen!=expected_seed_words) begin
                    abort_transaction();
                end else begin
                    feed_idx<=0;
                    state<=M_START;
                end
            end
        end

        M_START:
            if(merkle_start)
                state<=M_RUN;

        M_RUN: begin
            if(merkle_in_valid && merkle_in_ready)
                feed_idx<=feed_idx+1'b1;

            if(merkle_out_valid && merkle_out_ready)
                root_words_seen<=root_words_seen+1'b1;

            if(merkle_error) begin
                abort_transaction();

            end else if(merkle_done) begin

                if(feed_idx!=expected_cmt_words ||
                   root_words_seen!=(s16>>1)) begin
                    abort_transaction();
                end else begin
                    challenge_idx<=0;
                    out_count<=0;
                    state<=D_START;
                end
            end
        end

        D_START:
            if(disclosure_start)
                state<=D_READ;

        D_READ:
            state<=D_FEED;

        D_FEED: begin
            if(disclosure_error) begin
                abort_transaction();

            end else if(disclosure_challenge_valid &&
                        disclosure_challenge_ready) begin

                if(challenge_idx==t-1'b1) begin
                    state<=D_EMIT;
                end else begin
                    challenge_idx<=challenge_idx+1'b1;
                    state<=D_READ;
                end
            end
        end

        D_EMIT: begin
            if(out_valid && out_ready)
                out_count<=out_count+1'b1;

            if(disclosure_error) begin
                abort_transaction();

            end else if(disclosure_done) begin

                if(out_count!=(proof_phase?
                               proof_words:path_words) ||
                   disclosure_published_count>cap) begin

                    abort_transaction();

                end else if(!proof_phase) begin

                    path_count<=disclosure_published_count;
                    proof_phase<=1;
                    challenge_idx<=0;
                    out_count<=0;
                    state<=D_START;

                end else begin

                    proof_count<=disclosure_published_count;
                    state<=DRAIN;
                end
            end
        end

        DRAIN: if(!locked) begin
            state<=IDLE;
            done<=1;
        end

        ABORT: begin
            state<=IDLE;
            done<=1;
            error<=1;
        end

        default:
            abort_transaction();

        endcase
    end
end


assign bus_rst_n=dp_rst_n;
assign bus_request_owner=2'd2;
assign locked=bus_locked;
assign bus_tree_request_owner=request_owner;
assign resource_owner=bus_tree_resource_owner;
assign bus_seed_start=seed_start;
assign bus_seed_profile=active_profile;
assign bus_seed_in_data=in_data[7:0];
assign bus_seed_in_valid=seed_in_valid;
assign seed_in_ready=bus_seed_in_ready;
assign seed_out_data=bus_seed_out_data;
assign seed_out_leaf=bus_seed_out_leaf;
assign seed_out_word=bus_seed_out_word;
assign seed_out_valid=bus_seed_out_valid;
assign bus_seed_out_ready=seed_out_ready;
assign seed_busy=bus_seed_busy;
assign seed_done=bus_seed_done;
assign seed_error=bus_seed_error;
assign bus_merkle_start=merkle_start;
assign bus_merkle_profile=active_profile;
assign bus_merkle_in_data=in_data;
assign bus_merkle_in_valid=merkle_in_valid;
assign merkle_in_ready=bus_merkle_in_ready;
assign merkle_out_data=bus_merkle_out_data;
assign merkle_out_word=bus_merkle_out_word;
assign merkle_out_valid=bus_merkle_out_valid;
assign bus_merkle_out_ready=merkle_out_ready;
assign merkle_busy=bus_merkle_busy;
assign merkle_done=bus_merkle_done;
assign merkle_error=bus_merkle_error;
assign bus_disclosure_start=disclosure_start;
assign bus_disclosure_op=disclosure_op;
assign bus_disclosure_profile=active_profile;
assign bus_disclosure_salt=salt;
assign bus_disclosure_payload_words=16'd0;
assign bus_disclosure_challenge_bit=mask_bit;
assign bus_disclosure_challenge_valid=disclosure_challenge_valid;
assign disclosure_challenge_ready=bus_disclosure_challenge_ready;
assign bus_disclosure_in_data=32'd0;
assign bus_disclosure_in_valid=1'b0;
assign disclosure_out_data=bus_disclosure_out_data;
assign disclosure_out_valid=bus_disclosure_out_valid;
assign bus_disclosure_out_ready=disclosure_out_ready;
assign disclosure_out_node=bus_disclosure_out_node;
assign disclosure_out_word=bus_disclosure_out_word;
assign disclosure_busy=bus_disclosure_busy;
assign disclosure_done=bus_disclosure_done;
assign disclosure_error=bus_disclosure_error;
assign disclosure_published_count=bus_disclosure_published_count;
endmodule
