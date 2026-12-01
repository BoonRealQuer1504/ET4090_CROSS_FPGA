`timescale 1ns/1ps

module tb_cross_merkle_tree_ctrl_shared;

    reg clk = 0;
    always #10 clk = ~clk;

    reg rst_n = 0;
    reg start = 0;
    reg [4:0] profile = 0;

    reg [31:0] in_data = 0;
    reg in_valid = 0;
    wire in_ready;

    wire [31:0] out_data;
    wire [3:0] out_word;
    wire out_valid;
    reg out_ready = 0;

    wire busy, done, error;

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

    cross_merkle_tree_ctrl_shared dut (
        .clk(clk), .rst_n(rst_n),
        .start(start), .profile(profile),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .out_data(out_data),
        .out_word(out_word),
        .out_valid(out_valid),
        .out_ready(out_ready),

        .busy(busy), .done(done), .error(error),

        .mem_wr_valid(mem_wr_valid),
        .mem_wr_ready(mem_wr_ready),
        .mem_wr_bank(mem_wr_bank),
        .mem_wr_node(mem_wr_node),
        .mem_wr_word(mem_wr_word),
        .mem_wr_data(mem_wr_data),
        .mem_wr_error(mem_wr_error),

        .mem_rd_valid(mem_rd_valid),
        .mem_rd_ready(mem_rd_ready),
        .mem_rd_bank(mem_rd_bank),
        .mem_rd_node(mem_rd_node),
        .mem_rd_word(mem_rd_word),

        .mem_rsp_valid(mem_rsp_valid),
        .mem_rsp_ready(mem_rsp_ready),
        .mem_rsp_data(mem_rsp_data),
        .mem_rsp_error(mem_rsp_error),

        .shake_start(shake_start),
        .shake_mode(shake_mode),
        .shake_msg_len(shake_msg_len),
        .shake_out_len(shake_out_len),
        .shake_dsc(shake_dsc),

        .shake_in_data(shake_in_data),
        .shake_in_valid(shake_in_valid),
        .shake_in_ready(shake_in_ready),

        .shake_out_data(shake_out_data),
        .shake_out_valid(shake_out_valid),
        .shake_out_ready(shake_out_ready),

        .shake_busy(shake_busy),
        .shake_done(shake_done),
        .shake_error(shake_error)
    );

    cross_tree_memory u_memory (
        .clk(clk), .rst_n(rst_n),

        .wr_valid(mem_wr_valid),
        .wr_ready(mem_wr_ready),
        .wr_bank(mem_wr_bank),
        .wr_node(mem_wr_node),
        .wr_word(mem_wr_word),
        .wr_data(mem_wr_data),
        .wr_error(mem_wr_error),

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

    // Test data
    reg [31:0] input_words [0:13311];
    reg [31:0] reference_nodes [0:26607];
    reg seen [0:26607];

    integer call_parent [0:830];
    integer call_child [0:830];
    integer call_length [0:830];

    integer fd, scan, cases, record_index;
    integer profile_id, case_id;
    integer t, digest_bytes, node_count;
    integer expected_calls, digest_words;

    integer sent, writes, roots, calls_seen;
    integer completed_calls;
    integer absorbed, squeezed;
    integer absorb_sum, squeeze_sum;
    integer stall_cycles, cycles;
    integer addr;
    integer expected_absorb;

    integer total_writes = 0;
    integer total_input = 0;
    integer total_roots = 0;
    integer total_calls = 0;
    integer total_absorb = 0;
    integer total_squeeze = 0;
    integer total_stalls = 0;

    reg active = 0;
    reg last_input_fire;
    reg held_output;
    reg [31:0] held_data;
    reg [3:0] held_word;
    reg [7:0] expected_byte;

    time wave_hash_start;
    time wave_root_start;
    reg wave_root_found;

    task fail;
        input [8*120-1:0] message;
        begin
            $display("FAIL: %0s", message);
            $display("profile=%0d case=%0d state=%0d time=%0d ns",
                profile_id, case_id, dut.u_fabric.u_merkle.state, $time);
            $finish;
        end
    endtask

    // Scoreboard
    always @(posedge clk) begin
        if (active && rst_n) begin
            last_input_fire = in_valid && in_ready;

            if (last_input_fire)
                sent = sent + 1;

            if ((error && !(start && !busy)) || mem_wr_error ||
                (mem_rsp_valid && mem_rsp_error) || shake_error)
                fail("Unexpected error");

            if (mem_wr_valid && mem_wr_ready) begin
                if (mem_wr_bank !== 1'b1)
                    fail("Wrong write bank");

                if (mem_wr_node >= node_count ||
                    mem_wr_word >= digest_words)
                    fail("Invalid RAM write address");

                addr = mem_wr_node * digest_words
                     + mem_wr_word;

                if (seen[addr])
                    fail("Duplicate RAM write");

                if (mem_wr_data !== reference_nodes[addr]) begin
                    $display(
                        "Node=%0d word=%0d got=%08h expected=%08h",
                        mem_wr_node, mem_wr_word, mem_wr_data,
                        reference_nodes[addr]
                    );
                    fail("RAM word mismatch");
                end

                seen[addr] = 1;
                writes = writes + 1;

                if (profile_id == 1 && case_id == 0 &&
                    calls_seen == 1 &&
                    mem_wr_node == call_parent[0] &&
                    mem_wr_word == digest_words-1)
                    $display(
                        "WAVE 1: WaveRestoreZoom {%0d ns} {%0d ns}",
                        wave_hash_start-100, $time+200
                    );
            end

            if (mem_rd_valid && mem_rd_ready) begin
                if (mem_rd_bank !== 1'b1)
                    fail("Wrong read bank");
            end

            if (shake_start) begin
                if (calls_seen >= expected_calls)
                    fail("Unexpected SHAKE invocation");

                if (dut.u_fabric.u_merkle.parent_node !== call_parent[calls_seen] ||
                    dut.u_fabric.u_merkle.child_first !== call_child[calls_seen] ||
                    shake_msg_len !== call_length[calls_seen] ||
                    shake_out_len !== digest_bytes ||
                    shake_dsc !== 16'h8000 ||
                    shake_mode !== (digest_bytes != 32))
                    fail("Wrong SHAKE configuration");

                if (profile_id == 1 && case_id == 0 &&
                    calls_seen == 0)
                    wave_hash_start = $time;

                calls_seen = calls_seen + 1;
                absorbed = 0;
                squeezed = 0;
            end

            if (shake_in_valid && shake_in_ready) begin
                if (calls_seen == 0)
                    fail("SHAKE input before start");

                if (absorbed >= call_length[calls_seen-1])
                    fail("Excess SHAKE message bytes");

                addr = call_child[calls_seen-1] * digest_words
                     + absorbed / 4;

                expected_byte = reference_nodes[addr]
                              >> (8 * (absorbed % 4));

                if (shake_in_data !== expected_byte)
                    fail("SHAKE message byte mismatch");

                absorbed = absorbed + 1;
                absorb_sum = absorb_sum + 1;
            end

            if (shake_out_valid && shake_out_ready) begin
                if (calls_seen == 0 || squeezed >= digest_bytes)
                    fail("Unexpected SHAKE digest byte");

                addr = call_parent[calls_seen-1] * digest_words
                     + squeezed / 4;

                expected_byte = reference_nodes[addr]
                              >> (8 * (squeezed % 4));

                if (shake_out_data !== expected_byte)
                    fail("SHAKE digest byte mismatch");

                squeezed = squeezed + 1;
                squeeze_sum = squeeze_sum + 1;
            end

            if (shake_done) begin
                if (calls_seen != completed_calls + 1)
                    fail("Unexpected SHAKE completion");

                if (absorbed != call_length[calls_seen-1] ||
                    squeezed != digest_bytes)
                    fail("Incorrect SHAKE transaction length");

                completed_calls = completed_calls + 1;
            end

            // Verify ready/valid stability under backpressure
            if (held_output) begin
                if (out_valid !== 1'b1 ||
                    out_data !== held_data ||
                    out_word !== held_word)
                    fail("Root output changed during stall");
            end

            held_output = out_valid && !out_ready;

            if (held_output) begin
                held_data = out_data;
                held_word = out_word;
                stall_cycles = stall_cycles + 1;
            end

            if (out_valid) begin
                if (record_index == cases-1 && !wave_root_found) begin
                    wave_root_start = $time;
                    wave_root_found = 1;
                end

                if (out_ready) begin
                    if (roots >= digest_words)
                        fail("Excess root words");

                    if (out_word !== roots ||
                        out_data !== reference_nodes[roots])
                        fail("Merkle root mismatch");

                    roots = roots + 1;
                end
            end
        end
    end

    task read_case;
        integer i;
        begin
            scan = $fscanf(fd, "%d %d %d %d %d %d",
                profile_id, case_id, t, digest_bytes,
                node_count, expected_calls);

            if (scan != 6)
                fail("Cannot read vector header");

            digest_words = digest_bytes / 4;

            for (i = 0; i < t*digest_words; i = i+1) begin
                scan = $fscanf(fd, "%h", input_words[i]);
                if (scan != 1)
                    fail("Cannot read input word");
            end

            for (i = 0; i < node_count*digest_words; i = i+1) begin
                scan = $fscanf(fd, "%h", reference_nodes[i]);
                if (scan != 1)
                    fail("Cannot read reference node");
                seen[i] = 0;
            end

            expected_absorb = 0;

            for (i = 0; i < expected_calls; i = i+1) begin
                scan = $fscanf(fd, "%d %d %d",
                    call_parent[i], call_child[i], call_length[i]);

                if (scan != 3)
                    fail("Cannot read SHAKE descriptor");

                expected_absorb = expected_absorb + call_length[i];
            end
        end
    endtask

    task run_case;
        integer i;
        begin
            sent = 0;
            writes = 0;
            roots = 0;
            calls_seen = 0;
            completed_calls = 0;
            absorbed = 0;
            squeezed = 0;
            absorb_sum = 0;
            squeeze_sum = 0;
            stall_cycles = 0;
            cycles = 0;

            last_input_fire = 0;
            held_output = 0;
            wave_root_found = 0;

            @(negedge clk);
            active = 1;
            profile = profile_id;
            start = 1;
            in_valid = 0;
            out_ready = 0;

            @(negedge clk);
            start = 0;

            while (done !== 1'b1) begin

                cycles = cycles + 1;

                if (cycles > 2000000)
                    fail("Transaction timeout");

                if (!in_valid || last_input_fire) begin
                    if (sent < t*digest_words &&
                        cycles % 4 != 0) begin
                        in_valid = 1;
                        in_data = input_words[sent];
                    end else begin
                        in_valid = 0;
                    end
                end

                out_ready = (cycles % 5 >= 2);

                // Try start while busy using invalid profile
                if (profile_id == 0 && case_id == 0 &&
                    cycles == 12) begin
                    start = 1;
                    profile = 31;
                end else begin
                    start = 0;
                    profile = profile_id;
                end

                @(negedge clk);
            end

            active = 0;
            in_valid = 0;
            start = 0;
            out_ready = 0;

            if (error !== 1'b0 ||
                sent != t*digest_words ||
                writes != node_count*digest_words ||
                roots != digest_words ||
                calls_seen != expected_calls ||
                completed_calls != expected_calls ||
                absorb_sum != expected_absorb ||
                squeeze_sum != expected_calls*digest_bytes)
                fail("Incorrect transaction totals");

            for (i = 0; i < node_count*digest_words; i = i+1)
                if (!seen[i])
                    fail("Missing RAM word");

            total_writes = total_writes + writes;
            total_input = total_input + sent;
            total_roots = total_roots + roots;
            total_calls = total_calls + calls_seen;
            total_absorb = total_absorb + absorb_sum;
            total_squeeze = total_squeeze + squeeze_sum;
            total_stalls = total_stalls + stall_cycles;

            $display(
                "PASS: profile=%0d case=%0d t=%0d nodes=%0d",
                profile_id, case_id, t, node_count
            );

            $display(
                "      RAM=%0d root=%0d SHAKE=%0d cycles=%0d",
                writes, roots, calls_seen, cycles
            );

            $display("      output stalls=%0d", stall_cycles);

            if (profile_id == 0 && case_id == 0)
                $display("PASS: busy-start ignored");

            if (record_index == cases-1 && wave_root_found)
                $display(
                    "WAVE 2: WaveRestoreZoom {%0d ns} {%0d ns}",
                    wave_root_start-200, $time+100
                );

            @(negedge clk);
        end
    endtask

    task reset_during_hash;
        integer i;
        begin
            active = 0;

            @(negedge clk);
            profile = profile_id;
            start = 1;
            out_ready = 1;

            @(negedge clk);
            start = 0;

            for (i = 0; i < t*digest_words; i = i+1) begin
                in_valid = 1;
                in_data = input_words[i];

                @(posedge clk);
                while (in_ready !== 1'b1)
                    @(posedge clk);

                @(negedge clk);
            end

            in_valid = 0;

            wait (shake_busy === 1'b1);
            @(negedge clk);

            rst_n = 0;
            repeat (3) @(negedge clk);
            rst_n = 1;
            out_ready = 0;

            @(negedge clk);

            if (busy || shake_busy || out_valid)
                fail("Reset recovery failed");

            $display("PASS: reset during SHAKE transaction");
        end
    endtask

    initial begin
        repeat (4) @(negedge clk);
        rst_n = 1;

        // Invalid profile
        @(negedge clk);
        profile = 31;
        start = 1;

        @(negedge clk);
        start = 0;

        wait (done === 1'b1);

        if (error !== 1'b1)
            fail("Invalid profile not rejected");

        $display("PASS: invalid profile");

        @(negedge clk);

        fd = $fopen(
            "tb/tree/vectors/merkle_tree_rtl_vectors.txt", "r"
        );

        if (fd == 0)
            fail("Cannot open vector file");

        scan = $fscanf(fd, "%d", cases);

        if (scan != 1 || cases != 36)
            fail("Invalid number of test vectors");

        for (record_index = 0;
             record_index < cases;
             record_index = record_index+1) begin

            read_case;
            run_case;

            if (record_index == 0)
                reset_during_hash;
        end

        $fclose(fd);

        if (total_writes != 319288 ||
            total_input != 177352 ||
            total_roots != 432 ||
            total_calls != 11296 ||
            total_absorb != 1275424 ||
            total_squeeze != 567744 ||
            total_stalls == 0)
            fail("Incorrect regression totals");

        $display("PASS: 18/18 CROSS parameter sets");
        $display("PASS: 36/36 Merkle Tree transactions");
        $display("PASS: %0d RAM word comparisons", total_writes);
        $display("PASS: %0d commitment input words", total_input);
        $display("PASS: %0d root word comparisons", total_roots);
        $display("PASS: %0d SHAKE invocations", total_calls);
        $display("PASS: %0d SHAKE message bytes", total_absorb);
        $display("PASS: %0d SHAKE digest bytes", total_squeeze);
        $display("PASS: %0d output stall cycles", total_stalls);
        $display("PASS: Merkle Tree Unit regression");

        repeat (10) @(negedge clk);
        $finish;
    end

    initial begin
        #500000000;
        fail("Global watchdog timeout");
    end

endmodule
