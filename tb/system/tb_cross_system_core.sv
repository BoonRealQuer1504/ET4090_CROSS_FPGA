`timescale 1ns/1ps
module tb_cross_system_core;
reg  clk = 0;
reg  rst_n = 0;
reg [1:0] request_owner = 0;
wire [1:0] resource_owner;
wire  locked;
wire [3:0] accepted_start;
wire [3:0] rejected_start;
reg  sample_start = 0;
reg  sample_mode_shake256 = 0;
reg [15:0] sample_msg_len = 0;
reg [15:0] sample_dsc = 0;
reg [1:0] sample_field0 = 0;
reg  sample_nonzero0 = 0;
reg [15:0] sample_count0 = 0;
reg [15:0] sample_budget0 = 0;
reg [1:0] sample_field1 = 0;
reg  sample_nonzero1 = 0;
reg [15:0] sample_count1 = 0;
reg [15:0] sample_budget1 = 0;
reg [15:0] sample_tail_len = 0;
reg [7:0] sample_in_data = 0;
reg  sample_in_valid = 0;
wire  sample_in_ready;
wire [8:0] sample_data;
wire  sample_valid;
reg  sample_ready = 0;
wire  sample_segment;
wire [7:0] sample_tail_data;
wire  sample_tail_valid;
reg  sample_tail_ready = 0;
wire  sample_busy;
wire  sample_done;
wire  sample_error;
reg  challenge_start = 0;
reg  challenge_mode_shake256 = 0;
reg [15:0] challenge_msg_len = 0;
reg [9:0] challenge_length_t = 0;
reg [9:0] challenge_weight_w = 0;
reg [15:0] challenge_byte_budget = 0;
reg [7:0] challenge_in_data = 0;
reg  challenge_in_valid = 0;
wire  challenge_in_ready;
wire  challenge_out_bit;
wire [9:0] challenge_out_index;
wire  challenge_out_valid;
reg  challenge_out_ready = 0;
wire  challenge_busy;
wire  challenge_done;
wire  challenge_error;
reg [1:0] tree_request_owner = 0;
wire [1:0] tree_resource_owner;
wire  tree_locked;
reg  seed_start = 0;
reg [4:0] seed_profile = 0;
reg [7:0] seed_in_data = 0;
reg  seed_in_valid = 0;
wire  seed_in_ready;
wire [31:0] seed_out_data;
wire [9:0] seed_out_leaf;
wire [3:0] seed_out_word;
wire  seed_out_valid;
reg  seed_out_ready = 0;
wire  seed_busy;
wire  seed_done;
wire  seed_error;
reg  merkle_start = 0;
reg [4:0] merkle_profile = 0;
reg [31:0] merkle_in_data = 0;
reg  merkle_in_valid = 0;
wire  merkle_in_ready;
wire [31:0] merkle_out_data;
wire [3:0] merkle_out_word;
wire  merkle_out_valid;
reg  merkle_out_ready = 0;
wire  merkle_busy;
wire  merkle_done;
wire  merkle_error;
reg  disclosure_start = 0;
reg [1:0] disclosure_op = 0;
reg [4:0] disclosure_profile = 0;
reg [511:0] disclosure_salt = 0;
reg [15:0] disclosure_payload_words = 0;
reg  disclosure_challenge_bit = 0;
reg  disclosure_challenge_valid = 0;
wire  disclosure_challenge_ready;
reg [31:0] disclosure_in_data = 0;
reg  disclosure_in_valid = 0;
wire  disclosure_in_ready;
wire [31:0] disclosure_out_data;
wire  disclosure_out_valid;
reg  disclosure_out_ready = 0;
wire [10:0] disclosure_out_node;
wire [3:0] disclosure_out_word;
wire  disclosure_busy;
wire  disclosure_done;
wire  disclosure_error;
wire [10:0] disclosure_published_count;
reg  raw_start = 0;
reg  raw_mode_shake256 = 0;
reg [15:0] raw_msg_len = 0;
reg [15:0] raw_out_len = 0;
reg [15:0] raw_dsc = 0;
reg [7:0] raw_in_data = 0;
reg  raw_in_valid = 0;
wire  raw_in_ready;
wire [7:0] raw_out_data;
wire  raw_out_valid;
reg  raw_out_ready = 0;
wire  raw_busy;
wire  raw_done;
wire  raw_error;
reg [1:0] arith_field_sel = 0;
reg [1:0] arith_opcode = 0;
reg [8:0] arith_a = 0;
reg [8:0] arith_b = 0;
wire [8:0] arith_result;
wire  arith_valid;
always #5 clk = ~clk;
cross_system_core dut (
    .clk(clk),
    .rst_n(rst_n),
    .request_owner(request_owner),
    .resource_owner(resource_owner),
    .locked(locked),
    .accepted_start(accepted_start),
    .rejected_start(rejected_start),
    .sample_start(sample_start),
    .sample_mode_shake256(sample_mode_shake256),
    .sample_msg_len(sample_msg_len),
    .sample_dsc(sample_dsc),
    .sample_field0(sample_field0),
    .sample_nonzero0(sample_nonzero0),
    .sample_count0(sample_count0),
    .sample_budget0(sample_budget0),
    .sample_field1(sample_field1),
    .sample_nonzero1(sample_nonzero1),
    .sample_count1(sample_count1),
    .sample_budget1(sample_budget1),
    .sample_tail_len(sample_tail_len),
    .sample_in_data(sample_in_data),
    .sample_in_valid(sample_in_valid),
    .sample_in_ready(sample_in_ready),
    .sample_data(sample_data),
    .sample_valid(sample_valid),
    .sample_ready(sample_ready),
    .sample_segment(sample_segment),
    .sample_tail_data(sample_tail_data),
    .sample_tail_valid(sample_tail_valid),
    .sample_tail_ready(sample_tail_ready),
    .sample_busy(sample_busy),
    .sample_done(sample_done),
    .sample_error(sample_error),
    .challenge_start(challenge_start),
    .challenge_mode_shake256(challenge_mode_shake256),
    .challenge_msg_len(challenge_msg_len),
    .challenge_length_t(challenge_length_t),
    .challenge_weight_w(challenge_weight_w),
    .challenge_byte_budget(challenge_byte_budget),
    .challenge_in_data(challenge_in_data),
    .challenge_in_valid(challenge_in_valid),
    .challenge_in_ready(challenge_in_ready),
    .challenge_out_bit(challenge_out_bit),
    .challenge_out_index(challenge_out_index),
    .challenge_out_valid(challenge_out_valid),
    .challenge_out_ready(challenge_out_ready),
    .challenge_busy(challenge_busy),
    .challenge_done(challenge_done),
    .challenge_error(challenge_error),
    .tree_request_owner(tree_request_owner),
    .tree_resource_owner(tree_resource_owner),
    .tree_locked(tree_locked),
    .seed_start(seed_start),
    .seed_profile(seed_profile),
    .seed_in_data(seed_in_data),
    .seed_in_valid(seed_in_valid),
    .seed_in_ready(seed_in_ready),
    .seed_out_data(seed_out_data),
    .seed_out_leaf(seed_out_leaf),
    .seed_out_word(seed_out_word),
    .seed_out_valid(seed_out_valid),
    .seed_out_ready(seed_out_ready),
    .seed_busy(seed_busy),
    .seed_done(seed_done),
    .seed_error(seed_error),
    .merkle_start(merkle_start),
    .merkle_profile(merkle_profile),
    .merkle_in_data(merkle_in_data),
    .merkle_in_valid(merkle_in_valid),
    .merkle_in_ready(merkle_in_ready),
    .merkle_out_data(merkle_out_data),
    .merkle_out_word(merkle_out_word),
    .merkle_out_valid(merkle_out_valid),
    .merkle_out_ready(merkle_out_ready),
    .merkle_busy(merkle_busy),
    .merkle_done(merkle_done),
    .merkle_error(merkle_error),
    .disclosure_start(disclosure_start),
    .disclosure_op(disclosure_op),
    .disclosure_profile(disclosure_profile),
    .disclosure_salt(disclosure_salt),
    .disclosure_payload_words(disclosure_payload_words),
    .disclosure_challenge_bit(disclosure_challenge_bit),
    .disclosure_challenge_valid(disclosure_challenge_valid),
    .disclosure_challenge_ready(disclosure_challenge_ready),
    .disclosure_in_data(disclosure_in_data),
    .disclosure_in_valid(disclosure_in_valid),
    .disclosure_in_ready(disclosure_in_ready),
    .disclosure_out_data(disclosure_out_data),
    .disclosure_out_valid(disclosure_out_valid),
    .disclosure_out_ready(disclosure_out_ready),
    .disclosure_out_node(disclosure_out_node),
    .disclosure_out_word(disclosure_out_word),
    .disclosure_busy(disclosure_busy),
    .disclosure_done(disclosure_done),
    .disclosure_error(disclosure_error),
    .disclosure_published_count(disclosure_published_count),
    .raw_start(raw_start),
    .raw_mode_shake256(raw_mode_shake256),
    .raw_msg_len(raw_msg_len),
    .raw_out_len(raw_out_len),
    .raw_dsc(raw_dsc),
    .raw_in_data(raw_in_data),
    .raw_in_valid(raw_in_valid),
    .raw_in_ready(raw_in_ready),
    .raw_out_data(raw_out_data),
    .raw_out_valid(raw_out_valid),
    .raw_out_ready(raw_out_ready),
    .raw_busy(raw_busy),
    .raw_done(raw_done),
    .raw_error(raw_error),
    .arith_field_sel(arith_field_sel),
    .arith_opcode(arith_opcode),
    .arith_a(arith_a),
    .arith_b(arith_b),
    .arith_result(arith_result),
    .arith_valid(arith_valid)
);
localparam [191:0] SAMPLE0_CFG = 192'h00001234002000100000007f005a0001007f008d007f007f;
localparam integer SAMPLE0_MSG_BASE = 0, SAMPLE0_MSG_LEN = 32;
localparam integer SAMPLE0_OUT_BASE = 32, SAMPLE0_OUT_LEN = 254;
localparam integer SAMPLE0_TAIL_BASE = 286, SAMPLE0_TAIL_LEN = 16;
localparam [191:0] SAMPLE1_CFG = 192'h0001123400200010000000bb0086000100bb00d200bb00bb;
localparam integer SAMPLE1_MSG_BASE = 302, SAMPLE1_MSG_LEN = 32;
localparam integer SAMPLE1_OUT_BASE = 334, SAMPLE1_OUT_LEN = 374;
localparam integer SAMPLE1_TAIL_BASE = 708, SAMPLE1_TAIL_LEN = 16;
localparam [95:0] CHALL_CFG = 96'h00000020009d005201c9003d;
localparam integer CHALL_MSG_BASE = 724, CHALL_MSG_LEN = 32;
localparam integer CHALL_OUT_BASE = 756, CHALL_OUT_LEN = 157;
localparam integer PROFILE = 0;
localparam integer T = 157;
localparam integer NODES = 162;
localparam integer SW = 4;
localparam integer HW = 8;
localparam integer CAP = 82;
localparam integer W = 82;
localparam integer PC = 82;
localparam integer QC = 82;
localparam integer SC = 0;
localparam integer HC = 5;
localparam integer TREE_CALLS = 5;
localparam integer SEED_MSG_BASE = 913, SEED_MSG_LEN = 48;
localparam integer SEED_NODES_BASE = 961, SEED_NODES_LEN = 648;
localparam integer SEED_LEAVES_BASE = 1609, SEED_LEAVES_LEN = 628;
localparam integer HASH_LEAVES_BASE = 2237, HASH_LEAVES_LEN = 1256;
localparam integer HASH_NODES_BASE = 3493, HASH_NODES_LEN = 1296;
localparam integer ROOT_BASE = 4789, ROOT_LEN = 8;
localparam integer SALT_BASE = 4797, SALT_LEN = 8;
localparam integer DISC_CHALL_BASE = 4805, DISC_CHALL_LEN = 157;
localparam integer PATH_BASE = 4962, PATH_LEN = 328;
localparam integer PROOF_BASE = 5290, PROOF_LEN = 656;
localparam integer PATH_NODES_BASE = 5946, PATH_NODES_LEN = 82;
localparam integer PROOF_NODES_BASE = 6028, PROOF_NODES_LEN = 82;
localparam integer REBUILD_NODES_BASE = 6110, REBUILD_NODES_LEN = 82;
localparam integer REBUILD_BASE = 6192, REBUILD_LEN = 328;
localparam integer RAW_MSG_BASE = 6520, RAW_MSG_LEN = 28;
localparam integer RAW_DSC = 42300;
localparam integer RAW_OUT_BASE = 6548, RAW_OUT_LEN = 32;
localparam integer VECTOR_WORDS = 6580;
reg [31:0] vec [0:VECTOR_WORDS-1];

reg [31:0] emitted_path [0:PATH_LEN-1];
reg [31:0] emitted_proof [0:PROOF_LEN-1];
reg [31:0] built_root [0:HW-1];

integer job = -1;
integer completed = 0, rejects = 0, stalls = 0, arithmetic_checks = 0;
integer sha_calls = 0, sha_done_count = 0, writes = 0;
integer write_index;
reg seen [0:HASH_NODES_LEN-1];
integer selected_owner = 0;

integer ar_seq = 0;
reg ar_pending = 0;
reg [8:0] ar_expected = 0;
reg ar_expected_valid = 0;
integer p, a_calc, b_calc, calc;
reg [8:0] old_expected;
reg old_valid, old_pending;
integer j;
time first_job_time, lock_time, root_time;

task automatic fail(input string reason);
    begin
        $display("FAIL: job=%0d time=%0t %s", job, $time, reason);
        $fatal(1, "%s", reason);
    end
endtask

// Check stream stability under backpressure.
reg sample_held=0, tail_held=0, chall_held=0, seed_held=0;
reg merkle_held=0, disc_held=0, raw_held=0;
reg [9:0] sample_prev;
reg [7:0] tail_prev, raw_prev;
reg [10:0] chall_prev;
reg [45:0] seed_prev;
reg [35:0] merkle_prev;
reg [46:0] disc_prev;

always @(posedge clk) begin
    if (!rst_n) begin
        sample_held=0;
        tail_held=0;
        chall_held=0;
        seed_held=0;
        merkle_held=0;
        disc_held=0;
        raw_held=0;
    end else begin
        if (sample_held && (sample_valid!==1 || {sample_segment,sample_data}!==sample_prev)) fail("sample stall");
        if (tail_held && (sample_tail_valid!==1 || sample_tail_data!==tail_prev)) fail("tail stall");
        if (chall_held && (challenge_out_valid!==1 || {challenge_out_index,challenge_out_bit}!==chall_prev)) fail("challenge stall");
        if (seed_held && (seed_out_valid!==1 || {seed_out_leaf,seed_out_word,seed_out_data}!==seed_prev)) fail("seed stall");
        if (merkle_held && (merkle_out_valid!==1 || {merkle_out_word,merkle_out_data}!==merkle_prev)) fail("merkle stall");
        if (disc_held && (disclosure_out_valid!==1 || {disclosure_out_node,disclosure_out_word,disclosure_out_data}!==disc_prev)) fail("disclosure stall");
        if (raw_held && (raw_out_valid!==1 || raw_out_data!==raw_prev)) fail("raw stall");

        sample_held=sample_valid && !sample_ready;
        sample_prev={sample_segment,sample_data};

        tail_held=sample_tail_valid && !sample_tail_ready;
        tail_prev=sample_tail_data;

        chall_held=challenge_out_valid && !challenge_out_ready;
        chall_prev={challenge_out_index,challenge_out_bit};

        seed_held=seed_out_valid && !seed_out_ready;
        seed_prev={seed_out_leaf,seed_out_word,seed_out_data};

        merkle_held=merkle_out_valid && !merkle_out_ready;
        merkle_prev={merkle_out_word,merkle_out_data};

        disc_held=disclosure_out_valid && !disclosure_out_ready;
        disc_prev={disclosure_out_node,disclosure_out_word,disclosure_out_data};

        raw_held=raw_out_valid && !raw_out_ready;
        raw_prev=raw_out_data;

        stalls=stalls+sample_held+tail_held+chall_held
                     +seed_held+merkle_held+disc_held+raw_held;
    end
end

// Ownership, SHAKE and memory monitoring.
always @(posedge clk) if (rst_n) begin
    if (locked && resource_owner !== selected_owner[1:0])
        fail("owner changed under lock");

    if (locked && accepted_start != 0)
        fail("start accepted while locked");

    if ((accepted_start & (accepted_start-1)) != 0)
        fail("multiple accepts");

    if (rejected_start != 0) begin
        if (!locked || accepted_start != 0)
            fail("unexpected rejection");

        rejects=rejects+$countones(rejected_start);
    end

    if (job >= 0) begin
        if ((job!=0 && job!=9) && (sample_busy || sample_done || sample_valid || sample_tail_valid))
            fail("inactive Sample Unit");

        if (job!=1 && (challenge_busy || challenge_done || challenge_out_valid))
            fail("inactive Challenge2");

        if (job!=2 && (seed_busy || seed_done || seed_out_valid))
            fail("inactive Seed Tree");

        if (job!=3 && (merkle_busy || merkle_done || merkle_out_valid))
            fail("inactive Merkle Tree");

        if ((job<4 || job>7) && (disclosure_busy || disclosure_done || disclosure_out_valid))
            fail("inactive Disclosure");

        if (job!=8 && (raw_busy || raw_done || raw_out_valid))
            fail("inactive raw client");

        if (dut.xof_start) begin
            if (!(locked || accepted_start!=0) || dut.xof_busy)
                fail("illegal physical SHAKE launch");

            sha_calls=sha_calls+1;
        end

        if (dut.xof_done)
            sha_done_count=sha_done_count+1;

        if (dut.u_tree.mem_wr_valid && dut.u_tree.mem_wr_ready) begin

            if (job!=2 && job!=3 && job!=6 && job!=7)
                fail("unexpected RAM write");

            if (dut.u_tree.mem_wr_bank !== ((job==3 || job==7)?1'b1:1'b0))
                fail("wrong RAM bank");

            if (dut.u_tree.mem_wr_node >= NODES ||
                dut.u_tree.mem_wr_word >= ((job==3 || job==7)? HW:SW))
                fail("RAM address");

            if (job==2 || job==6) begin
                write_index=dut.u_tree.mem_wr_node*SW+dut.u_tree.mem_wr_word;
                if (dut.u_tree.mem_wr_data !== vec[SEED_NODES_BASE+write_index])
                    fail("seed RAM write mismatch");
            end else begin
                write_index=dut.u_tree.mem_wr_node*HW+dut.u_tree.mem_wr_word;
                if (dut.u_tree.mem_wr_data !== vec[HASH_NODES_BASE+write_index])
                    fail("hash RAM write mismatch");
            end

            if (seen[write_index])
                fail("duplicate RAM write");

            seen[write_index]=1;
            writes=writes+1;
        end

        if (dut.u_tree.mem_wr_error || dut.u_tree.mem_rsp_error || dut.xof_error)
            fail("unexpected shared resource error");
    end
end

// Independent arithmetic activity.
always @(negedge clk) if (rst_n) begin
    ar_seq=ar_seq+1;
    arith_field_sel=ar_seq%3;
    arith_opcode=(ar_seq/3)%3;

    p=(arith_field_sel==0)?7:((arith_field_sel==1)?127:509);

    arith_a=(ar_seq*17+3)%p;
    arith_b=(ar_seq*29+5)%p;

    if (ar_seq%17==0)
        arith_a=p;
end

always @(posedge clk) begin
    if (!rst_n)
        ar_pending=0;
    else begin
        old_expected=ar_expected;
        old_valid=ar_expected_valid;
        old_pending=ar_pending;

        a_calc=arith_a;
        b_calc=arith_b;

        calc=(arith_field_sel==0)?7:((arith_field_sel==1)?127:509);

        ar_expected_valid=(
            arith_field_sel!=3 &&
            arith_opcode!=3 &&
            a_calc<calc &&
            b_calc<calc
        );

        if (!ar_expected_valid)
            ar_expected=0;
        else case(arith_opcode)
            0: ar_expected=(a_calc+b_calc)%calc;
            1: ar_expected=(a_calc+calc-b_calc)%calc;
            2: ar_expected=(a_calc*b_calc)%calc;
            default: ar_expected=0;
        endcase

        ar_pending=1;

        #1;

        if (old_pending && locked) begin
            if (arith_valid !== old_valid || arith_result !== old_expected)
                fail("concurrent arithmetic mismatch");

            arithmetic_checks=arithmetic_checks+1;
        end
    end
end

task automatic clear_starts;
    begin
        sample_start=0;
        challenge_start=0;
        seed_start=0;
        merkle_start=0;
        disclosure_start=0;
        raw_start=0;
    end
endtask

task automatic clear_streams;
    begin
        sample_in_valid=0;
        sample_ready=0;
        sample_tail_ready=0;

        challenge_in_valid=0;
        challenge_out_ready=0;

        seed_in_valid=0;
        seed_out_ready=0;

        merkle_in_valid=0;
        merkle_out_ready=0;

        disclosure_in_valid=0;
        disclosure_challenge_valid=0;
        disclosure_out_ready=0;

        raw_in_valid=0;
        raw_out_ready=0;
    end
endtask

task automatic run_job(input integer id);
    reg [191:0] s_cfg;

    integer in_base, in_len, out_base, out_len;
    integer tail_base, tail_count;
    integer expected_calls, expected_writes, expected_pub, node_base;
    integer sent, got, tail_got, ch_sent, cycles, ones, k;
    integer expected_node, expected_word;

    reg done_now, error_now, busy_now;
    reg in_fire, out_fire;
    reg [31:0] data_now;
    reg ch_fire, tail_fire;
    reg ready_now;

    begin
        @(negedge clk);

        if (locked || dut.xof_busy || tree_locked)
            fail("not idle at transaction boundary");

        clear_starts();
        clear_streams();

        job=id;
        sha_calls=0;
        sha_done_count=0;
        writes=0;

        for(k=0;k<HASH_NODES_LEN;k=k+1)
            seen[k]=0;

        in_base=0;
        in_len=0;
        out_base=0;
        out_len=0;
        tail_base=0;
        tail_count=0;

        expected_calls=1;
        expected_writes=0;
        expected_pub=0;
        node_base=0;

        sent=0;
        got=0;
        tail_got=0;
        ch_sent=0;
        cycles=0;
        ones=0;

        case(id)
            0,9: begin
                selected_owner=0;
                s_cfg=(id==0)?SAMPLE0_CFG:SAMPLE1_CFG;

                sample_mode_shake256=s_cfg[176];
                sample_dsc=s_cfg[175:160];
                sample_msg_len=s_cfg[159:144];
                sample_tail_len=s_cfg[143:128];

                sample_field0=s_cfg[113:112];
                sample_nonzero0=s_cfg[114];
                sample_count0=s_cfg[111:96];
                sample_budget0=s_cfg[95:80];

                sample_field1=s_cfg[65:64];
                sample_nonzero1=s_cfg[66];
                sample_count1=s_cfg[63:48];
                sample_budget1=s_cfg[47:32];

                in_base=(id==0)?SAMPLE0_MSG_BASE:SAMPLE1_MSG_BASE;
                in_len=sample_msg_len;

                out_base=(id==0)?SAMPLE0_OUT_BASE:SAMPLE1_OUT_BASE;
                out_len=s_cfg[31:16]+s_cfg[15:0];

                tail_base=(id==0)?SAMPLE0_TAIL_BASE:SAMPLE1_TAIL_BASE;
                tail_count=sample_tail_len;

                sample_start=1;
            end

            1: begin
                selected_owner=1;

                challenge_mode_shake256=CHALL_CFG[80];
                challenge_msg_len=CHALL_CFG[79:64];
                challenge_length_t=CHALL_CFG[57:48];
                challenge_weight_w=CHALL_CFG[41:32];
                challenge_byte_budget=CHALL_CFG[31:16];

                in_base=CHALL_MSG_BASE;
                in_len=CHALL_MSG_LEN;
                out_base=CHALL_OUT_BASE;
                out_len=CHALL_OUT_LEN;

                challenge_start=1;
            end

            2: begin
                selected_owner=2;
                tree_request_owner=0;
                seed_profile=PROFILE;

                in_base=SEED_MSG_BASE;
                in_len=SEED_MSG_LEN;
                out_base=SEED_LEAVES_BASE;
                out_len=SEED_LEAVES_LEN;

                expected_calls=TREE_CALLS;
                expected_writes=SEED_NODES_LEN;
                seed_start=1;
            end

            3: begin
                selected_owner=2;
                tree_request_owner=1;
                merkle_profile=PROFILE;

                in_base=HASH_LEAVES_BASE;
                in_len=HASH_LEAVES_LEN;
                out_base=ROOT_BASE;
                out_len=ROOT_LEN;

                expected_calls=TREE_CALLS;
                expected_writes=HASH_NODES_LEN;
                merkle_start=1;
            end

            4,5,6,7: begin
                selected_owner=2;
                tree_request_owner=2;
                disclosure_profile=PROFILE;

                case(id)
                    4: begin
                        disclosure_op=0;
                        out_base=PATH_BASE;
                        out_len=PATH_LEN;
                        expected_pub=PC;
                        expected_calls=0;
                        node_base=PATH_NODES_BASE;
                    end

                    5: begin
                        disclosure_op=2;
                        out_base=PROOF_BASE;
                        out_len=PROOF_LEN;
                        expected_pub=QC;
                        expected_calls=0;
                        node_base=PROOF_NODES_BASE;
                    end

                    6: begin
                        disclosure_op=1;
                        in_base=PATH_BASE;
                        in_len=PATH_LEN;
                        out_base=REBUILD_BASE;
                        out_len=REBUILD_LEN;
                        expected_pub=PC;
                        expected_calls=SC;
                        expected_writes=PC*SW+2*SC*SW;
                        node_base=REBUILD_NODES_BASE;
                    end

                    7: begin
                        disclosure_op=3;
                        in_base=PROOF_BASE;
                        in_len=PROOF_LEN;
                        out_base=ROOT_BASE;
                        out_len=ROOT_LEN;
                        expected_pub=QC;
                        expected_calls=HC;
                        expected_writes=(QC+HC)*HW;
                    end
                endcase

                disclosure_salt=0;

                for(k=0;k<SALT_LEN;k=k+1)
                    disclosure_salt[k*32+:32]=vec[SALT_BASE+k];

                disclosure_payload_words=in_len;
                disclosure_start=1;
            end

            8: begin
                selected_owner=3;
                raw_mode_shake256=0;
                raw_msg_len=RAW_MSG_LEN;
                raw_out_len=RAW_OUT_LEN;
                raw_dsc=RAW_DSC;

                in_base=RAW_MSG_BASE;
                in_len=RAW_MSG_LEN;
                out_base=RAW_OUT_BASE;
                out_len=RAW_OUT_LEN;

                raw_start=1;
            end

            default: fail("unknown job");
        endcase

        request_owner=selected_owner;

        if(id==0)
            first_job_time=$time;

        @(posedge clk);

        if(accepted_start !== (4'b0001<<selected_owner))
            fail("transaction not accepted");

        #1;

        if (!locked || resource_owner!==selected_owner[1:0])
            fail("lock not acquired");

        @(negedge clk);
        clear_starts();
        done_now=0;

        while(!done_now) begin
            cycles=cycles+1;

            if(cycles>2000000)
                fail("timeout");

            clear_starts();
            request_owner=selected_owner;

            if(id==2)
                tree_request_owner=0;

            // Competing starts while another job owns SHAKE.
            if(cycles==4) begin
                case(id)
                    0: begin
                        request_owner=3;
                        raw_start=1;
                        lock_time=$time;
                    end

                    1: begin
                        request_owner=0;
                        sample_start=1;
                    end

                    2: begin
                        request_owner=2;
                        tree_request_owner=1;
                        merkle_start=1;
                    end

                    3: begin
                        request_owner=1;
                        challenge_start=1;
                    end

                    8: begin
                        request_owner=2;
                        tree_request_owner=0;
                        seed_start=1;
                    end
                endcase
            end

            ready_now=(cycles%5>=2);

            case(id)
                0,9: begin
                    sample_in_valid=(sent<in_len);
                    if(sample_in_valid)
                        sample_in_data=vec[in_base+sent][7:0];

                    sample_ready=ready_now;
                    sample_tail_ready=(cycles%3!=0);
                end

                1: begin
                    challenge_in_valid=(sent<in_len);
                    if(challenge_in_valid)
                        challenge_in_data=vec[in_base+sent][7:0];

                    challenge_out_ready=ready_now;
                end

                2: begin
                    seed_in_valid=(sent<in_len);
                    if(seed_in_valid)
                        seed_in_data=vec[in_base+sent][7:0];

                    seed_out_ready=ready_now;
                end

                3: begin
                    merkle_in_valid=(sent<in_len);
                    if(merkle_in_valid)
                        merkle_in_data=vec[in_base+sent];

                    merkle_out_ready=ready_now;
                end

                4,5,6,7: begin
                    disclosure_challenge_valid=(ch_sent<T);

                    if(disclosure_challenge_valid)
                        disclosure_challenge_bit=vec[DISC_CHALL_BASE+ch_sent][0];

                    disclosure_in_valid=(sent<in_len);

                    if(disclosure_in_valid) begin
                        if(id==6)
                            disclosure_in_data=emitted_path[sent];
                        else if(id==7)
                            disclosure_in_data=emitted_proof[sent];
                        else
                            disclosure_in_data=0;
                    end

                    disclosure_out_ready=ready_now;
                end

                8: begin
                    raw_in_valid=(sent<in_len);
                    if(raw_in_valid)
                        raw_in_data=vec[in_base+sent][7:0];

                    raw_out_ready=ready_now;
                end
            endcase

            @(posedge clk);

            in_fire=0;
            out_fire=0;
            tail_fire=0;
            ch_fire=0;
            data_now=0;

            case(id)
                0,9: begin
                    in_fire=sample_in_valid&&sample_in_ready;
                    out_fire=sample_valid&&sample_ready;
                    data_now=sample_data;

                    tail_fire=sample_tail_valid&&sample_tail_ready;

                    if(out_fire && sample_segment !== (got>=s_cfg[31:16]))
                        fail("sample segment");

                    if(tail_fire) begin
                        if(tail_got>=tail_count || sample_tail_data!==vec[tail_base+tail_got][7:0])
                            fail("tail data");

                        tail_got=tail_got+1;
                    end
                end

                1: begin
                    in_fire=challenge_in_valid&&challenge_in_ready;
                    out_fire=challenge_out_valid&&challenge_out_ready;
                    data_now=challenge_out_bit;

                    if(out_fire) begin
                        if(challenge_out_index!==got[9:0])
                            fail("challenge index");

                        ones=ones+challenge_out_bit;
                    end
                end

                2: begin
                    in_fire=seed_in_valid&&seed_in_ready;
                    out_fire=seed_out_valid&&seed_out_ready;
                    data_now=seed_out_data;

                    if(out_fire && (seed_out_leaf!=got/SW || seed_out_word!=got%SW))
                        fail("seed order");
                end

                3: begin
                    in_fire=merkle_in_valid&&merkle_in_ready;
                    out_fire=merkle_out_valid&&merkle_out_ready;
                    data_now=merkle_out_data;

                    if(out_fire && merkle_out_word!=got)
                        fail("root order");
                end

                4,5,6,7: begin
                    in_fire=disclosure_in_valid&&disclosure_in_ready;
                    ch_fire=disclosure_challenge_valid&&disclosure_challenge_ready;

                    out_fire=disclosure_out_valid&&disclosure_out_ready;
                    data_now=disclosure_out_data;

                    if(id==7 && disclosure_out_valid && got==0)
                        root_time=$time;

                    if(out_fire) begin
                        expected_word=(id==4 || id==6)?got%SW:got%HW;

                        if(id==7)
                            expected_node=0;

                        else if(id==4 && got>=PC*SW || id==5 && got>=QC*HW)
                            expected_node=2047;

                        else
                            expected_node=vec[node_base+got/((id==4 || id==6)?SW:HW)];

                        if(disclosure_out_node!=expected_node ||
                           (expected_node!=2047 && disclosure_out_word!=expected_word))
                            fail("disclosure order");
                    end
                end

                8: begin
                    in_fire=raw_in_valid&&raw_in_ready;
                    out_fire=raw_out_valid&&raw_out_ready;
                    data_now=raw_out_data;
                end
            endcase

            if(in_fire)
                sent=sent+1;

            if(ch_fire)
                ch_sent=ch_sent+1;

            if(out_fire) begin
                if(got>=out_len || data_now !== vec[out_base+got]) begin
                    $display(
                        "out index=%0d got=%08h expected=%08h",
                        got,data_now,vec[out_base+got]
                    );
                    fail("output mismatch");
                end

                if(id==3)
                    built_root[got]=data_now;

                if(id==4)
                    emitted_path[got]=data_now;

                if(id==5)
                    emitted_proof[got]=data_now;

                if(id==7 && data_now!==built_root[got])
                    fail("recomputed root differs from real constructed root");

                got=got+1;
            end

            #1;

            case(id)
                0,9: begin
                    done_now=sample_done;
                    error_now=sample_error;
                    busy_now=sample_busy;
                end

                1: begin
                    done_now=challenge_done;
                    error_now=challenge_error;
                    busy_now=challenge_busy;
                end

                2: begin
                    done_now=seed_done;
                    error_now=seed_error;
                    busy_now=seed_busy;
                end

                3: begin
                    done_now=merkle_done;
                    error_now=merkle_error;
                    busy_now=merkle_busy;
                end

                4,5,6,7: begin
                    done_now=disclosure_done;
                    error_now=disclosure_error;
                    busy_now=disclosure_busy;
                end

                8: begin
                    done_now=raw_done;
                    error_now=raw_error;
                    busy_now=raw_busy;
                end
            endcase

            if(error_now)
                fail("client error");

            if(!done_now && !busy_now)
                fail("busy cleared before done");

            @(negedge clk);
        end

        clear_starts();
        clear_streams();

        if (error_now || busy_now || sent!=in_len ||
            got!=out_len || tail_got!=tail_count)
            fail("transaction totals");

        if(id>=4 && id<=7 &&
           (ch_sent!=T || disclosure_published_count!=expected_pub))
            fail("disclosure totals");

        if(id==1 && ones!=challenge_weight_w)
            fail("challenge weight");

        @(negedge clk);

        if(locked || tree_locked || dut.xof_busy)
            fail("resource not released");

        if(sha_calls!=expected_calls ||
           sha_done_count!=expected_calls ||
           writes!=expected_writes) begin

            $display(
                "SHAKE starts=%0d dones=%0d expected=%0d writes=%0d expected=%0d",
                sha_calls,sha_done_count,expected_calls,
                writes,expected_writes
            );

            fail("physical resource totals");
        end

        if(id==7)
            for(k=0;k<HW;k=k+1)
                if(!seen[k])
                    fail("root not actually written");

        completed=completed+1;

        $display(
            "PASS: job=%0d owner=%0d in=%0d out=%0d SHAKE=%0d RAM=%0d cycles=%0d",
            id,selected_owner,sent,got,sha_calls,writes,cycles
        );

        if(id>=4 && id<=7)
            $display(
                "PASS: shared-memory disclosure op=%0d words=%0d",
                disclosure_op,got
            );

        if(id==8)
            $display("PASS: independent raw SHAKE128 + DSC, 32 bytes");

        if(id==7)
            $display(
                "WAVE 3: WaveRestoreZoom {%0d ns} {%0d ns}",
                root_time-200,$time+100
            );

        job=-1;

        @(negedge clk);
    end
endtask

initial begin
    $timeformat(-9,0," ns",10);

    $readmemh("tb/system/vectors/system_core_vectors.hex",vec);

    rst_n=0;
    repeat(5) @(negedge clk);

    rst_n=1;
    repeat(3) @(negedge clk);

    for(j=0;j<10;j=j+1)
        run_job(j);

    if(completed!=10 || rejects!=5 ||
       stalls==0 || arithmetic_checks==0)
        fail("regression totals");

    $display(
        "WAVE 1: WaveRestoreZoom {%0d ns} {%0d ns}",
        first_job_time-50,$time+100
    );

    $display(
        "WAVE 2: WaveRestoreZoom {%0d ns} {%0d ns}",
        lock_time-30,lock_time+150
    );

    $display("PASS: %0d rejected competing starts under active lock",rejects);
    $display("PASS: %0d concurrent arithmetic equivalence checks",arithmetic_checks);
    $display("PASS: %0d output stall cycles",stalls);
    $display("PASS: 10 valid cross-subsystem transactions without reset");
    $display("PASS: P5.1 integrated computation subsystem");

    $finish;
end

initial begin
    #250000000;
    fail("global watchdog");
end

endmodule
