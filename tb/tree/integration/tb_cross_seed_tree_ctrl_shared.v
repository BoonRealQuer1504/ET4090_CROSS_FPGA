`timescale 1ns/1ps

module tb_cross_seed_tree_ctrl_shared;

    reg clk = 0;
    always #10 clk = ~clk;

    reg rst_n = 0;
    reg start = 0;
    reg [4:0] profile = 0;

    reg [7:0] in_data = 0;
    reg in_valid = 0;
    wire in_ready;

    wire [31:0] out_data;
    wire [9:0] out_leaf;
    wire [3:0] out_word;
    wire out_valid;
    reg out_ready = 0;

    wire busy, done, error;

    // Tree memory signals
    wire mem_wr_valid, mem_wr_ready;
    wire mem_wr_bank;
    wire [10:0] mem_wr_node;
    wire [3:0] mem_wr_word;
    wire [31:0] mem_wr_data;
    wire mem_wr_error;

    wire mem_rd_valid, mem_rd_ready;
    wire mem_rd_bank;
    wire [10:0] mem_rd_node;
    wire [3:0] mem_rd_word;

    wire mem_rsp_valid, mem_rsp_ready;
    wire [31:0] mem_rsp_data;
    wire mem_rsp_error;

    // SHAKE signals
    wire shake_start, shake_mode;
    wire [15:0] shake_msg_len;
    wire [15:0] shake_out_len;
    wire [15:0] shake_dsc;

    wire [7:0] shake_in_data;
    wire shake_in_valid, shake_in_ready;

    wire [7:0] shake_out_data;
    wire shake_out_valid, shake_out_ready;

    wire shake_busy, shake_done, shake_error;

    cross_seed_tree_ctrl_shared dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .profile(profile),

        .in_data(in_data),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .out_data(out_data),
        .out_leaf(out_leaf),
        .out_word(out_word),
        .out_valid(out_valid),
        .out_ready(out_ready),

        .busy(busy),
        .done(done),
        .error(error),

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
        .clk(clk),
        .rst_n(rst_n),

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
        .clk(clk),
        .rst_n(rst_n),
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

    // Maximum configuration:
    // 1663 nodes * 8 words = 13304
    // 832 leaves * 8 words = 6656

    reg [7:0] input_bytes [0:95];

    reg [31:0] expected_nodes [0:13303];
    reg [31:0] expected_leaves [0:6655];

    reg [15:0] expected_dsc [0:831];
    reg [15:0] expected_length [0:831];

    reg seen [0:13303];

    integer fd, rc;
    integer num_cases;
    integer case_no;
    integer case_id;
    integer pid;

    integer seed_bytes;
    integer seed_words;
    integer t;
    integer nodes;
    integer calls;

    integer expected_node_words;
    integer expected_leaf_words;

    integer case_node_words = 0;
    integer case_leaf_words = 0;
    integer case_shake_calls = 0;
    integer case_shake_in = 0;
    integer case_shake_out = 0;
    integer case_stalls = 0;

    integer total_node_words = 0;
    integer total_leaf_words = 0;
    integer total_shake_calls = 0;
    integer total_stalls = 0;

    integer tick = 0;
    integer start_tick;
    integer index;
    integer i;

    reg active = 0;

    reg stalled = 0;
    reg [31:0] held_data;
    reg [9:0] held_leaf;
    reg [3:0] held_word;

    task fail;
        input [8*128-1:0] message;
        begin
            $display(
                "FAIL: profile=%0d case=%0d %0s",
                pid, case_id, message
            );
            $finish;
        end
    endtask

    // Exercise output backpressure
    always @(negedge clk) begin
        out_ready <= rst_n &&
                     (tick % 7 != 1) &&
                     (tick % 7 != 2);
    end

    // Transaction monitors
    always @(posedge clk) begin

        tick = tick + 1;

        if (rst_n && active) begin

            if (error || mem_wr_error || shake_error)
                fail("Unexpected controller/IP error");

            // Check every RAM write
            if (mem_wr_valid && mem_wr_ready) begin

                if (mem_wr_bank !== 1'b0)
                    fail("Wrong memory bank");

                if ((^mem_wr_node === 1'bx) ||
                    (^mem_wr_word === 1'bx))
                    fail("Unknown RAM address");

                if (mem_wr_node >= nodes ||
                    mem_wr_word >= seed_words)
                    fail("RAM address out of bounds");

                index = mem_wr_node * seed_words +
                        mem_wr_word;

                if (seen[index] !== 1'b0)
                    fail("Duplicate RAM word write");

                if (mem_wr_data !==
                    expected_nodes[index]) begin

                    $display(
                        "node=%0d word=%0d got=%08h expected=%08h",
                        mem_wr_node,
                        mem_wr_word,
                        mem_wr_data,
                        expected_nodes[index]
                    );

                    fail("RAM data mismatch");
                end

                seen[index] = 1'b1;

                case_node_words = case_node_words + 1;
            end

            // Check read interface
            if (mem_rd_valid && mem_rd_ready) begin

                if (mem_rd_bank !== 1'b0)
                    fail("Wrong read bank");

            end

            if (mem_rsp_valid &&
                mem_rsp_ready &&
                mem_rsp_error)
                fail("Unexpected memory read error");

            // Check every SHAKE invocation
            if (shake_start) begin

                if (case_shake_calls >= calls)
                    fail("Too many SHAKE calls");

                if (shake_dsc !==
                    expected_dsc[case_shake_calls])
                    fail("Incorrect parent DSC");

                if (shake_out_len !==
                    expected_length[case_shake_calls])
                    fail("Incorrect SHAKE output length");

                if (shake_msg_len !== seed_bytes * 3)
                    fail("Incorrect SHAKE message length");

                if (shake_mode !== (seed_bytes != 16))
                    fail("Incorrect SHAKE mode");

                case_shake_calls = case_shake_calls + 1;
            end

            if (shake_in_valid && shake_in_ready)
                case_shake_in = case_shake_in + 1;

            if (shake_out_valid && shake_out_ready)
                case_shake_out = case_shake_out + 1;

            // Output must remain stable while stalled
            if (stalled) begin

                if (out_valid !== 1'b1 ||
                    out_data !== held_data ||
                    out_leaf !== held_leaf ||
                    out_word !== held_word)
                    fail("Output changed under backpressure");

            end

            stalled = out_valid && !out_ready;

            if (stalled) begin

                held_data = out_data;
                held_leaf = out_leaf;
                held_word = out_word;

                case_stalls = case_stalls + 1;
            end

            // Check leaves in reference round order
            if (out_valid && out_ready) begin

                if (case_leaf_words >= expected_leaf_words)
                    fail("Too many output words");

                if (out_leaf !==
                    case_leaf_words / seed_words)
                    fail("Incorrect round seed order");

                if (out_word !==
                    case_leaf_words % seed_words)
                    fail("Incorrect output word order");

                if (out_data !==
                    expected_leaves[case_leaf_words]) begin

                    $display(
                        "leaf=%0d word=%0d got=%08h expected=%08h",
                        out_leaf,
                        out_word,
                        out_data,
                        expected_leaves[case_leaf_words]
                    );

                    fail("Round seed mismatch");
                end

                case_leaf_words = case_leaf_words + 1;
            end

        end else begin

            stalled = 1'b0;

        end
    end

    task pulse_start;
        input [4:0] p;
        begin
            @(negedge clk);
            profile = p;
            start = 1;

            @(negedge clk);
            start = 0;
        end
    endtask

    task send_input;
        input integer count;
        integer j;
        begin

            for (j = 0; j < count; j = j + 1) begin

                // Directed input gaps
                if (j % 7 == 0) begin
                    @(negedge clk);
                    in_valid = 0;
                end

                @(negedge clk);

                in_data = input_bytes[j];
                in_valid = 1;

                @(posedge clk);

                while (!in_ready)
                    @(posedge clk);

            end

            @(negedge clk);
            in_valid = 0;
        end
    endtask

    initial begin

        repeat (4) @(negedge clk);
        rst_n = 1;

        // Invalid profile
        pulse_start(5'd31);

        if (busy || !done || !error)
            fail("Invalid profile not rejected");

        $display("PASS: invalid profile");

        // Reset during an active SHAKE transaction
        for (i = 0; i < 48; i = i + 1)
            input_bytes[i] = 8'd0;

        pulse_start(5'd0);
        send_input(48);

        while (!shake_busy)
            @(negedge clk);

        rst_n = 0;

        repeat (4) @(negedge clk);
        rst_n = 1;

        @(negedge clk);

        if (busy || shake_busy ||
            mem_rsp_valid || error)
            fail("Reset recovery failed");

        $display("PASS: reset during SHAKE transaction");

        fd = $fopen(
            "tb/tree/vectors/seed_tree_rtl_vectors.txt",
            "r"
        );

        if (fd == 0)
            fail("Cannot open RTL vectors");

        rc = $fscanf(fd, "%d", num_cases);

        if (rc != 1 || num_cases != 36)
            fail("Invalid vector file header");

        for (case_no = 0;
             case_no < num_cases;
             case_no = case_no + 1) begin

            rc = $fscanf(
                fd, "%d %d %d %d %d %d",
                pid, case_id, seed_bytes,
                t, nodes, calls
            );

            if (rc != 6)
                fail("Invalid case header");

            seed_words = seed_bytes / 4;

            expected_node_words = nodes * seed_words;
            expected_leaf_words = t * seed_words;

            for (i = 0; i < seed_bytes * 3; i = i + 1) begin

                rc = $fscanf(fd, "%h", input_bytes[i]);

                if (rc != 1)
                    fail("Input vector read failed");
            end

            for (i = 0; i < expected_node_words; i = i + 1) begin

                rc = $fscanf(fd, "%h", expected_nodes[i]);

                if (rc != 1)
                    fail("Node vector read failed");

                seen[i] = 0;
            end

            for (i = 0; i < expected_leaf_words; i = i + 1) begin

                rc = $fscanf(fd, "%h", expected_leaves[i]);

                if (rc != 1)
                    fail("Leaf vector read failed");
            end

            for (i = 0; i < calls; i = i + 1) begin

                rc = $fscanf(
                    fd, "%d %d",
                    expected_dsc[i],
                    expected_length[i]
                );

                if (rc != 2)
                    fail("SHAKE vector read failed");
            end

            case_node_words = 0;
            case_leaf_words = 0;
            case_shake_calls = 0;
            case_shake_in = 0;
            case_shake_out = 0;
            case_stalls = 0;

            active = 1;

            start_tick = tick;

            pulse_start(pid[4:0]);

            // Attempt a new start while busy.
            // The active profile must remain unchanged.
            if (case_no == 0)
                pulse_start(5'd31);

            send_input(seed_bytes * 3);

            while (!done)
                @(negedge clk);

            if (error || busy)
                fail("Transaction completion failed");

            active = 0;

            if (case_node_words != expected_node_words)
                fail("Incomplete RAM writes");

            if (case_leaf_words != expected_leaf_words)
                fail("Incomplete leaf output");

            if (case_shake_calls != calls)
                fail("Incorrect number of SHAKE calls");

            if (case_shake_in !=
                calls * seed_bytes * 3)
                fail("Incorrect SHAKE input byte count");

            if (case_shake_out !=
                (nodes - 1) * seed_bytes)
                fail("Incorrect SHAKE output byte count");

            total_node_words = total_node_words +
                               case_node_words;

            total_leaf_words = total_leaf_words +
                               case_leaf_words;

            total_shake_calls = total_shake_calls +
                                case_shake_calls;

            total_stalls = total_stalls + case_stalls;

            $display(
                "PASS: profile=%0d case=%0d t=%0d nodes=%0d",
                pid, case_id, t, nodes
            );

            $display(
                "      RAM=%0d leaf=%0d SHAKE=%0d cycles=%0d",
                case_node_words,
                case_leaf_words,
                case_shake_calls,
                tick - start_tick
            );

            $display(
                "      output stall cycles=%0d",
                case_stalls
            );

            if (case_no == 0)
                $display("PASS: busy-start ignored");

            repeat (2) @(negedge clk);
        end

        $fclose(fd);

        if (total_node_words != 159644)
            fail("Total RAM word mismatch");

        if (total_leaf_words != 88676)
            fail("Total leaf word mismatch");

        if (total_shake_calls != 11296)
            fail("Total SHAKE call mismatch");

        if (total_stalls == 0)
            fail("Backpressure not exercised");

        $display("PASS: 18/18 CROSS parameter sets");
        $display("PASS: 36/36 Seed Tree transactions");
        $display("PASS: 159644 RAM word comparisons");
        $display("PASS: 88676 leaf word comparisons");
        $display("PASS: 11296 SHAKE invocations");
        $display("PASS: output stall cycles=%0d", total_stalls);
        $display("PASS: Seed Tree Unit regression");

        $finish;

    end

    initial begin
        #200000000;
        fail("Global simulation watchdog timeout");
    end

endmodule
