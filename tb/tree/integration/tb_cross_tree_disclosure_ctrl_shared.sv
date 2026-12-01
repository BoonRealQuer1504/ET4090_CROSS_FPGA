`timescale 1ns/1ps

module tb_cross_tree_disclosure_ctrl_shared;

    reg clk = 0;
    always #10 clk = ~clk;

    reg rst_n = 0;
    reg start = 0;
    reg [1:0] op = 0;
    reg [4:0] profile = 0;
    reg [511:0] salt = 0;
    reg [15:0] payload_words = 0;

    reg challenge_bit = 0;
    reg challenge_valid = 0;
    wire challenge_ready;

    reg [31:0] in_data = 0;
    reg in_valid = 0;
    wire in_ready;

    wire [31:0] out_data;
    wire out_valid;
    reg out_ready = 0;
    wire [10:0] out_node;
    wire [3:0] out_word;

    wire busy, done, error;
    wire [10:0] published_count;

    wire mem_wr_valid, mem_wr_ready, mem_wr_bank;
    wire [10:0] mem_wr_node;
    wire [3:0] mem_wr_word;
    wire [31:0] mem_wr_data;
    wire mem_wr_error;

    wire mem_rd_valid, mem_rd_ready, mem_rd_bank;
    wire [10:0] mem_rd_node;
    wire [3:0] mem_rd_word;

    wire mem_rsp_valid, mem_rsp_ready;
    wire [31:0] mem_rsp_data;
    wire mem_rsp_error;

    wire shake_start, shake_mode;
    wire [15:0] shake_msg_len, shake_out_len, shake_dsc;
    wire [7:0] shake_in_data, shake_out_data;
    wire shake_in_valid, shake_in_ready;
    wire shake_out_valid, shake_out_ready;
    wire shake_busy, shake_done, shake_error;

    cross_tree_disclosure_ctrl_shared dut (.*);

    // Testbench-only RAM preload interface
    reg host_mode = 0;
    reg host_valid = 0;
    reg host_bank = 0;
    reg [10:0] host_node = 0;
    reg [3:0] host_word = 0;
    reg [31:0] host_data = 0;

    wire ram_wr_ready, ram_wr_error;

    assign mem_wr_ready = !host_mode && ram_wr_ready;
    assign mem_wr_error = !host_mode && ram_wr_error;

    cross_tree_memory u_memory (
        .clk(clk), .rst_n(rst_n),

        .wr_valid(host_mode ? host_valid : mem_wr_valid),
        .wr_ready(ram_wr_ready),
        .wr_bank(host_mode ? host_bank : mem_wr_bank),
        .wr_node(host_mode ? host_node : mem_wr_node),
        .wr_word(host_mode ? host_word : mem_wr_word),
        .wr_data(host_mode ? host_data : mem_wr_data),
        .wr_error(ram_wr_error),

        .rd_valid(mem_rd_valid),
        .rd_ready(mem_rd_ready),
        .rd_bank(mem_rd_bank),
        .rd_node(mem_rd_node),
        .rd_word(mem_rd_word),

        .rsp_valid(mem_rsp_valid),
        .rsp_ready(mem_rsp_ready),
        .rsp_data(mem_rsp_data),
        .rsp_error(mem_rsp_error)
    );

    cross_shake_dsc u_shake (
        .clk(clk), .rst_n(rst_n),
        .start(shake_start),
        .mode_shake256(shake_mode),
        .msg_len(shake_msg_len),
        .out_len(shake_out_len),
        .dsc(shake_dsc),

        .in_data(shake_in_data),
        .in_valid(shake_in_valid),
        .in_ready(shake_in_ready),

        .out_data(shake_out_data),
        .out_valid(shake_out_valid),
        .out_ready(shake_out_ready),

        .busy(shake_busy),
        .done(shake_done),
        .error(shake_error)
    );

    reg [31:0] gold_seed [0:13303];
    reg [31:0] gold_hash [0:26607];

    reg [31:0] path_buf [0:13303];
    reg [31:0] proof_buf [0:26607];

    reg [31:0] selected_seeds [0:13303];
    integer selected_nodes [0:831];

    integer leaf_nodes [0:831];
    integer challenge_bits [0:831];

    reg known_leaf [0:1662];
    reg write_seen [0:26607];

    integer fd, rc, cases, record_index;

    integer pid, cid, t, s, n, cap, w;
    integer pc, qc, sc, hc, badmask;
    integer sw, hw;

    integer current_op;
    integer expected_out, expected_in;
    integer exp_pub, exp_hash, exp_writes;

    integer ch_sent, data_sent, out_got;
    integer hash_calls, writes, stalls, cycles;
    integer addr;

    integer total_valid = 0;
    integer total_bad_padding = 0;
    integer total_expected_padding = 0;
    integer total_input_words = 0;
    integer total_output_words = 0;
    integer total_ram_words = 0;
    integer total_hash_calls = 0;
    integer total_stalls = 0;

    reg active = 0;
    reg expected_error;
    reg last_ch_fire, last_data_fire;

    reg held_output;
    reg [31:0] held_data;
    reg [10:0] held_node;
    reg [3:0] held_word;
    reg [31:0] expected_word;

    time wave_hash_start;
    time wave_root_start;
    reg wave_root_found;

    task automatic fail(input string message);
        $display(
            "FAIL: %s profile=%0d case=%0d op=%0d state=%0d time=%0d ns",
            message, pid, cid, current_op, dut.u_fabric.u_disclosure.state, $time
        );
        $finish;
    endtask

    task automatic read_record;
        integer i, j, k;

        begin
            rc = $fscanf(
                fd, "%d %d %d %d %d %d %d %d %d %d %d %d",
                pid, cid, t, s, n, cap,
                w, pc, qc, sc, hc, badmask
            );

            if (rc != 12)
                fail("Cannot read record header");

            sw = s/4;
            hw = s/2;

            for (i = 0; i < n; i = i+1)
                known_leaf[i] = 0;

            salt = 0;

            for (i = 0; i < hw; i = i+1) begin
                rc = $fscanf(fd, "%h", salt[i*32 +: 32]);

                if (rc != 1)
                    fail("Cannot read salt");
            end

            for (i = 0; i < t; i = i+1) begin
                rc = $fscanf(fd, "%d %d",
                    challenge_bits[i], leaf_nodes[i]);

                if (rc != 2)
                    fail("Cannot read challenge");

                if (challenge_bits[i] == 0)
                    known_leaf[leaf_nodes[i]] = 1;
            end

            for (i = 0; i < n*sw; i = i+1) begin
                rc = $fscanf(fd, "%h", gold_seed[i]);

                if (rc != 1)
                    fail("Cannot read seed word");
            end

            for (i = 0; i < n*hw; i = i+1) begin
                rc = $fscanf(fd, "%h", gold_hash[i]);

                if (rc != 1)
                    fail("Cannot read hash word");
            end

            for (i = 0; i < cap*sw; i = i+1) begin
                rc = $fscanf(fd, "%h", path_buf[i]);

                if (rc != 1)
                    fail("Cannot read Path word");
            end

            for (i = 0; i < cap*hw; i = i+1) begin
                rc = $fscanf(fd, "%h", proof_buf[i]);

                if (rc != 1)
                    fail("Cannot read Proof word");
            end

            k = 0;

            for (i = 0; i < t; i = i+1) begin
                if (challenge_bits[i]) begin
                    selected_nodes[k] = leaf_nodes[i];

                    for (j = 0; j < sw; j = j+1)
                        selected_seeds[k*sw+j] =
                            gold_seed[leaf_nodes[i]*sw+j];

                    k = k+1;
                end
            end

            if (k != w)
                fail("Vector weight mismatch");

            total_expected_padding +=
                (badmask & 1) + ((badmask >> 1) & 1);
        end
    endtask

    task automatic load_bank(
        input integer bank,
        input integer poison
    );
        integer i, j, words;
        reg [31:0] value;

        begin
            words = bank ? hw : sw;

            @(negedge clk);
            host_mode = 1;
            host_bank = bank;

            for (i = 0; i < n; i = i+1) begin
                for (j = 0; j < words; j = j+1) begin

                    value = bank
                        ? gold_hash[i*words+j]
                        : gold_seed[i*words+j];

                    if (poison && (!bank || !known_leaf[i]))
                        value = ~value;

                    host_valid = 1;
                    host_node = i;
                    host_word = j;
                    host_data = value;

                    @(negedge clk);

                    if (!ram_wr_ready || ram_wr_error)
                        fail("RAM preload failed");
                end
            end

            host_valid = 0;
            host_mode = 0;
        end
    endtask

    // Scoreboard monitors only controller transactions
    always @(posedge clk) begin
        if (active && rst_n) begin

            last_ch_fire =
                challenge_valid && challenge_ready;

            last_data_fire =
                in_valid && in_ready;

            if (last_ch_fire)
                ch_sent = ch_sent+1;

            if (last_data_fire)
                data_sent = data_sent+1;

            if (mem_wr_error || shake_error ||
                (mem_rsp_valid && mem_rsp_error))
                fail("Unexpected shared resource error");

            if (mem_wr_valid && mem_wr_ready) begin

                if (!current_op[0] ||
                    mem_wr_bank !== current_op[1])
                    fail("Unexpected bank write");

                if (mem_wr_node >= n ||
                    mem_wr_word >= (current_op[1] ? hw : sw))
                    fail("Invalid controller RAM address");

                addr = mem_wr_node*
                    (current_op[1] ? hw : sw)+mem_wr_word;

                expected_word = current_op[1]
                    ? gold_hash[addr] : gold_seed[addr];

                if (write_seen[addr])
                    fail("Duplicate controller RAM write");

                if (mem_wr_data !== expected_word) begin
                    $display(
                        "Node=%0d word=%0d got=%08h expected=%08h",
                        mem_wr_node, mem_wr_word,
                        mem_wr_data, expected_word
                    );

                    fail("Reconstructed RAM word mismatch");
                end

                write_seen[addr] = 1;
                writes = writes+1;
            end

            if (mem_rd_valid && mem_rd_ready &&
                mem_rd_bank !== current_op[1])
                fail("Incorrect read bank");

            if (shake_start) begin

                if (current_op == 1) begin
                    if (shake_dsc !== {5'd0,dut.u_fabric.u_disclosure.scan_node} ||
                        shake_msg_len != 3*s ||
                        shake_out_len != 2*s)
                        fail("Seed expansion configuration");

                    if (pid == 1 && cid == 0 &&
                        !expected_error && hash_calls == 0)
                        wave_hash_start = $time;

                end else if (current_op == 3) begin
                    if (shake_dsc !== 16'h8000 ||
                        shake_out_len != 2*s)
                        fail("Merkle hash configuration");
                end else begin
                    fail("Unexpected SHAKE call");
                end

                hash_calls = hash_calls+1;
            end

            if (shake_done &&
                current_op == 1 &&
                pid == 1 && cid == 0 &&
                !expected_error && hash_calls == 1)
                $display(
                    "WAVE 1: WaveRestoreZoom {%0d ns} {%0d ns}",
                    wave_hash_start-100, $time+200
                );

            // Output stability under backpressure
            if (held_output) begin
                if (!out_valid ||
                    out_data !== held_data ||
                    out_node !== held_node ||
                    out_word !== held_word)
                    fail("Output changed under backpressure");
            end

            held_output = out_valid && !out_ready;

            if (held_output) begin
                held_data = out_data;
                held_node = out_node;
                held_word = out_word;
                stalls = stalls+1;
            end

            if (out_valid) begin

                if (expected_error)
                    fail("Output produced for rejected input");

                if (record_index == cases-1 &&
                    current_op == 3 && !wave_root_found) begin
                    wave_root_start = $time;
                    wave_root_found = 1;
                end

                if (out_ready) begin

                    if (out_got >= expected_out)
                        fail("Excess output words");

                    case (current_op)
                        0: expected_word = path_buf[out_got];
                        1: expected_word = selected_seeds[out_got];
                        2: expected_word = proof_buf[out_got];
                        3: expected_word = gold_hash[out_got];
                    endcase

                    if (out_data !== expected_word) begin
                        $display(
                            "Output index=%0d got=%08h expected=%08h",
                            out_got, out_data, expected_word
                        );

                        fail("Output mismatch");
                    end

                    if (current_op == 1 &&
                        (out_node !== selected_nodes[out_got/sw] ||
                         out_word != out_got%sw))
                        fail("Incorrect rebuilt seed order");

                    if (current_op == 3 &&
                        (out_node != 0 || out_word != out_got))
                        fail("Incorrect root word order");

                    if (((current_op == 0 && out_got >= pc*sw)
                         || (current_op == 2 && out_got >= qc*hw))
                        && out_node !== 11'h7ff)
                        fail("Incorrect padding marker");

                    out_got = out_got+1;
                end
            end
        end
    end

    task automatic run_op(
        input integer mode,
        input integer badpad,
        input integer badweight
    );
        integer i;
        integer node_word_count;
        integer padding_index;

        begin
            current_op = mode;
            expected_error = badpad || badweight;
            node_word_count = mode[1] ? hw : sw;

            exp_pub = mode[1] ? qc : pc;
            padding_index = exp_pub*node_word_count;

            expected_in = mode[0]
                ? cap*node_word_count : 0;

            case (mode)
                0: expected_out = cap*sw;
                1: expected_out = w*sw;
                2: expected_out = cap*hw;
                3: expected_out = hw;
            endcase

            exp_hash = (mode == 1) ? sc :
                       (mode == 3) ? hc : 0;

            exp_writes = (mode == 1)
                ? pc*sw + 2*sc*sw
                : (mode == 3)
                  ? qc*hw + hc*hw : 0;

            if (badpad) begin
                expected_out = 0;

                if (mode == 1) begin
                    exp_hash = 0;
                    exp_writes = pc*sw;
                end
            end

            if (badweight) begin
                expected_out = 0;
                exp_hash = 0;
                exp_writes = 0;
                exp_pub = 0;
            end

            for (i = 0; i < n*node_word_count; i = i+1)
                write_seen[i] = 0;

            ch_sent = 0;
            data_sent = 0;
            out_got = 0;
            hash_calls = 0;
            writes = 0;
            stalls = 0;
            cycles = 0;

            last_ch_fire = 0;
            last_data_fire = 0;
            held_output = 0;
            wave_root_found = 0;

            @(negedge clk);

            active = 1;
            op = mode;
            profile = pid;
            payload_words = expected_in;

            challenge_valid = 0;
            in_valid = 0;
            out_ready = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            while (done !== 1'b1) begin

                cycles = cycles+1;

                if (cycles > 2000000)
                    fail("Transaction timeout");

                if (!challenge_valid || last_ch_fire) begin
                    if (ch_sent < t && cycles%4 != 0) begin
                        challenge_valid = 1;
                        challenge_bit = badweight
                            ? 1'b0 : challenge_bits[ch_sent];
                    end else
                        challenge_valid = 0;
                end

                if (!in_valid || last_data_fire) begin
                    if (data_sent < expected_in &&
                        cycles%3 != 0) begin

                        in_valid = 1;

                        in_data = mode[1]
                            ? proof_buf[data_sent]
                            : path_buf[data_sent];

                        if (badpad && data_sent == padding_index)
                            in_data = in_data ^ 32'h00000001;

                    end else
                        in_valid = 0;
                end

                out_ready = (cycles%5 >= 2);

                // Busy start must not replace latched configuration
                if (pid == 0 && cid == 0 &&
                    mode == 0 && cycles == 12) begin
                    start = 1;
                    profile = 31;
                    op = 3;
                end else begin
                    start = 0;
                    profile = pid;
                    op = mode;
                end

                @(negedge clk);
            end

            active = 0;
            start = 0;
            challenge_valid = 0;
            in_valid = 0;
            out_ready = 0;

            if (error !== expected_error ||
                ch_sent != t ||
                out_got != expected_out ||
                hash_calls != exp_hash ||
                writes != exp_writes ||
                published_count != exp_pub)
                fail("Incorrect transaction totals");

            if (data_sent != (badweight ? 0 : expected_in))
                fail("Incorrect payload consumption");

            if (badweight) begin

                $display("PASS: invalid challenge weight");

            end else if (badpad) begin

                total_bad_padding++;

                $display(
                    "PASS: nonzero padding rejected profile=%0d case=%0d op=%0d",
                    pid, cid, mode
                );

            end else begin

                total_valid++;
                total_input_words += data_sent;
                total_output_words += out_got;
                total_ram_words += writes;
                total_hash_calls += hash_calls;
                total_stalls += stalls;

                $display(
                    "PASS: profile=%0d case=%0d op=%0d nodes=%0d",
                    pid, cid, mode, published_count
                );

                $display(
                    "      in=%0d out=%0d RAM=%0d SHAKE=%0d cycles=%0d",
                    data_sent, out_got, writes, hash_calls, cycles
                );

                if (pid == 0 && cid == 0 && mode == 0)
                    $display("PASS: busy-start ignored");

                if (record_index == cases-1 &&
                    mode == 3 && wave_root_found)
                    $display(
                        "WAVE 2: WaveRestoreZoom {%0d ns} {%0d ns}",
                        wave_root_start-200, $time+100
                    );
            end

            @(negedge clk);
        end
    endtask

    task automatic reject_config(
        input integer invalid_profile
    );
        begin
            @(negedge clk);
            profile = invalid_profile ? 31 : 0;
            op = 1;
            payload_words = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            wait (done === 1'b1);

            if (error !== 1'b1)
                fail("Invalid configuration accepted");

            if (invalid_profile)
                $display("PASS: invalid profile");
            else
                $display("PASS: invalid payload length");

            @(negedge clk);
        end
    endtask

    task automatic reset_during_challenge;
        begin
            @(negedge clk);
            profile = pid;
            op = 0;
            payload_words = 0;
            start = 1;

            @(negedge clk);
            start = 0;

            challenge_valid = 1;
            challenge_bit = 1;

            wait (challenge_ready === 1'b1);
            repeat (5) @(posedge clk);

            @(negedge clk);
            rst_n = 0;
            challenge_valid = 0;

            repeat (4) @(negedge clk);
            rst_n = 1;

            @(negedge clk);

            if (busy || out_valid || challenge_ready)
                fail("Reset recovery failed");

            $display("PASS: reset during challenge");
        end
    endtask

    initial begin
        repeat (4) @(negedge clk);
        rst_n = 1;

        reject_config(1);
        reject_config(0);

        fd = $fopen(
            "tb/tree/vectors/tree_disclosure_rtl_vectors.txt",
            "r"
        );

        if (fd == 0)
            fail("Cannot open vector file");

        rc = $fscanf(fd, "%d", cases);

        if (rc != 1 || cases != 36)
            fail("Unexpected vector count");

        for (record_index = 0;
             record_index < cases;
             record_index++) begin

            read_record;

            if (record_index == 0) begin
                reset_during_challenge;
                run_op(1, 0, 1);
            end

            // Signer: preload complete trees
            load_bank(0, 0);
            load_bank(1, 0);

            run_op(0, 0, 0);
            run_op(2, 0, 0);

            // Verifier: poison stale RAM before reconstruction
            load_bank(0, 1);
            run_op(1, 0, 0);

            load_bank(1, 1);
            run_op(3, 0, 0);

            // Directed padding rejection
            if (badmask & 1) begin
                load_bank(0, 1);
                run_op(1, 1, 0);
            end

            if (badmask & 2) begin
                load_bank(1, 1);
                run_op(3, 1, 0);
            end
        end

        $fclose(fd);

        if (total_valid != 144 ||
            total_bad_padding != total_expected_padding ||
            total_bad_padding == 0 ||
            total_stalls == 0)
            fail("Regression totals");

        $display("PASS: 18/18 CROSS parameter sets");
        $display("PASS: 36/36 challenge vectors");

        $display(
            "PASS: %0d successful disclosure transactions",
            total_valid
        );

        $display(
            "PASS: %0d nonzero padding rejections",
            total_bad_padding
        );

        $display("PASS: %0d input payload words", total_input_words);
        $display("PASS: %0d output word comparisons", total_output_words);
        $display("PASS: %0d RAM word comparisons", total_ram_words);
        $display("PASS: %0d SHAKE invocations", total_hash_calls);
        $display("PASS: %0d output stall cycles", total_stalls);
        $display("PASS: poisoned RAM reconstruction");
        $display("PASS: Tree Disclosure Unit regression");

        repeat (10) @(negedge clk);
        $finish;
    end

    initial begin
        #1000000000;
        fail("Global watchdog timeout");
    end

endmodule
