// P3.EVAL.3 - Sample Unit hardware self-test.
// DE2-115, CLOCK_50, Verilog-2001.

module cross_sample_unit_board_top (
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,
    output wire [17:0] LEDR,
    output wire [8:0]  LEDG
);

    // Asynchronous reset assertion, synchronous release.
    reg [1:0] reset_pipe;

    always @(posedge CLOCK_50 or negedge KEY[3]) begin
        if (!KEY[3])
            reset_pipe <= 2'b00;
        else
            reset_pipe <= {reset_pipe[0], 1'b1};
    end

    wire rst_n = reset_pipe[1];

    // Synchronize KEY0 and detect a falling edge.
    reg [1:0] key_sync;
    reg key_prev;

    wire start_pressed = key_prev && !key_sync[1];

    always @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n) begin
            key_sync <= 2'b11;
            key_prev <= 1'b1;
        end else begin
            key_sync <= {key_sync[0], KEY[0]};
            key_prev <= key_sync[1];
        end
    end

    localparam ST_IDLE   = 2'd0;
    localparam ST_LAUNCH = 2'd1;
    localparam ST_RUN    = 2'd2;
    localparam ST_RESULT = 2'd3;

    reg [1:0] state;
    reg [2:0] test_id;

    reg [2:0] byte_count;
    reg [5:0] sample_count;

    reg [7:0] pass_map;
    reg [8:0] last_sample;

    reg passed;
    reg failed;
    reg case_bad;

    reg [15:0] watchdog;

    // TC06 reuses vector 2 with insufficient randomness.
    // TC07 reuses vector 0 to check recovery.
    wire [2:0] vector_id =
        (test_id == 3'd6) ? 3'd2 :
        (test_id == 3'd7) ? 3'd0 :
                           test_id;

    wire expect_error = (test_id == 3'd6);

    wire mode_shake256 = (vector_id >= 3'd3);

    wire [1:0] field_sel =
        (vector_id >= 3'd3)
        ? vector_id - 3'd3
        : vector_id;

    wire [15:0] byte_budget =
        expect_error ? 16'd1 : 16'd200;

    wire [7:0] message_byte;
    wire [8:0] expected_sample;
    wire [15:0] expected_rejects;

    cross_sample_test_rom u_rom (
        .vector_id(vector_id),
        .byte_idx(byte_count[1:0]),
        .sample_idx(sample_count[4:0]),
        .message_byte(message_byte),
        .expected_sample(expected_sample),
        .expected_rejects(expected_rejects)
    );

    wire core_start = (state == ST_LAUNCH);
    wire core_busy;
    wire core_done;
    wire core_error;

    wire in_valid =
        (state == ST_RUN) && (byte_count < 3'd4);

    wire in_ready;

    wire [8:0] sample_data;
    wire sample_valid;

    // Reproduce downstream stalls from the RTL regression.
    wire sample_ready =
        (state == ST_RUN) &&
        (watchdog >= 16'd150) &&
        (watchdog[1:0] != 2'b00);

    wire [15:0] rejected_count;

    wire sample_fire = sample_valid && sample_ready;

    wire sample_mismatch =
        sample_fire &&
        (expect_error ||
         (sample_count >= 6'd32) ||
         (sample_data != expected_sample));

    cross_sample_unit u_sample (
        .clk(CLOCK_50),
        .rst_n(rst_n),
        .start(core_start),

        .mode_shake256(mode_shake256),
        .field_sel(field_sel),
        .msg_len(16'd4),
        .byte_budget(byte_budget),
        .num_samples(16'd32),

        .in_data(message_byte),
        .in_valid(in_valid),
        .in_ready(in_ready),

        .sample_data(sample_data),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),

        .busy(core_busy),
        .done(core_done),
        .error(core_error),
        .rejected_count(rejected_count)
    );

    always @(posedge CLOCK_50 or negedge rst_n) begin
        if (!rst_n) begin
            state        <= ST_IDLE;
            test_id      <= 3'd0;
            byte_count   <= 3'd0;
            sample_count <= 6'd0;
            pass_map     <= 8'd0;
            last_sample  <= 9'd0;
            passed       <= 1'b0;
            failed       <= 1'b0;
            case_bad     <= 1'b0;
            watchdog     <= 16'd0;
        end else begin
            case (state)

                ST_IDLE, ST_RESULT: begin
                    if (start_pressed && !failed) begin
                        test_id     <= 3'd0;
                        pass_map    <= 8'd0;
                        last_sample <= 9'd0;
                        passed      <= 1'b0;
                        failed      <= 1'b0;
                        state       <= ST_LAUNCH;
                    end
                end

                ST_LAUNCH: begin
                    byte_count   <= 3'd0;
                    sample_count <= 6'd0;
                    case_bad     <= 1'b0;
                    watchdog     <= 16'd0;
                    state        <= ST_RUN;
                end

                ST_RUN: begin
                    watchdog <= watchdog + 16'd1;

                    if (in_valid && in_ready)
                        byte_count <= byte_count + 3'd1;

                    if (sample_fire) begin
                        last_sample <= sample_data;

                        if (sample_count < 6'd32)
                            sample_count <= sample_count + 6'd1;

                        if (sample_mismatch)
                            case_bad <= 1'b1;
                    end

                    if (core_done) begin

                        if (case_bad ||
                            sample_mismatch ||
                            core_busy ||
                            (byte_count != 3'd4) ||
                            (core_error != expect_error) ||
                            (expect_error &&
                             sample_count != 6'd0) ||
                            (!expect_error &&
                             sample_count != 6'd32) ||
                            (!expect_error &&
                             rejected_count != expected_rejects)) begin

                            failed <= 1'b1;
                            state  <= ST_RESULT;

                        end else begin

                            pass_map[test_id] <= 1'b1;

                            if (test_id == 3'd7) begin
                                passed <= 1'b1;
                                state  <= ST_RESULT;
                            end else begin
                                test_id <= test_id + 3'd1;
                                state   <= ST_LAUNCH;
                            end
                        end

                    end else if (watchdog == 16'hFFFF) begin

                        // Timeout: require reset before restarting.
                        failed <= 1'b1;
                        state  <= ST_RESULT;

                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

    wire running =
        (state == ST_LAUNCH) || (state == ST_RUN);

    // Green LEDs:
    // LEDG0 = PASS
    // LEDG1 = BUSY
    // LEDG2 = FAIL
    // LEDG[5:3] = current test ID

    assign LEDG = {
        3'b000,
        test_id,
        failed,
        running,
        passed
    };

    // Red LEDs:
    // LEDR[17:10] = individual test PASS bitmap
    // LEDR[9] = unused
    // LEDR[8:0] = last accepted sample

    assign LEDR = {
        pass_map,
        1'b0,
        last_sample
    };

endmodule
