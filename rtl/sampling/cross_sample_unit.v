module cross_sample_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

    input  wire        mode_shake256,
    input  wire [1:0]  field_sel,
    input  wire [15:0] msg_len,
    input  wire [15:0] byte_budget,
    input  wire [15:0] num_samples,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire [8:0]  sample_data,
    output wire        sample_valid,
    input  wire        sample_ready,

    output wire        busy,
    output reg         done,
    output reg         error,
    output wire [15:0] rejected_count
);

    localparam IDLE   = 3'd0;
    localparam LAUNCH = 3'd1;
    localparam RUN    = 3'd2;
    localparam DRAIN  = 3'd3;
    localparam ABORT  = 3'd4;

    reg [2:0] state;

    reg mode_reg;
    reg [1:0] field_reg;
    reg [15:0] msg_len_reg;
    reg [15:0] budget_reg;
    reg [15:0] samples_reg;

    reg shake_finished;
    reg sampler_abort;

    wire shake_in_ready;
    wire [7:0] shake_out_data;
    wire shake_out_valid;
    wire shake_out_ready;
    wire shake_busy;
    wire shake_done;

    wire [7:0] fifo_data;
    wire fifo_wr_ready;
    wire fifo_rd_valid;
    wire [4:0] fifo_level;

    wire sampler_in_ready;
    wire sampler_valid;
    wire sampler_busy;
    wire sampler_done;
    wire sampler_error;

    assign busy = (state != IDLE);

    assign in_ready =
        (state == RUN) && shake_in_ready;

    assign shake_out_ready =
        (state == DRAIN) ? 1'b1 :
        (state == RUN)   ? fifo_wr_ready :
                           1'b0;

    assign sample_valid =
        (state == RUN) && sampler_valid;

    cross_shake u_shake (
        .clk(clk),
        .rst_n(rst_n),
        .start(state == LAUNCH),
        .mode_shake256(mode_reg),
        .msg_len(msg_len_reg),
        .out_len(budget_reg),

        .in_data(in_data),
        .in_valid(in_valid && (state == RUN)),
        .in_ready(shake_in_ready),

        .out_data(shake_out_data),
        .out_valid(shake_out_valid),
        .out_ready(shake_out_ready),

        .busy(shake_busy),
        .done(shake_done)
    );

    cross_fifo u_fifo (
        .clk(clk),
        .rst_n(rst_n),

        .clear((state == LAUNCH) ||
               (state == DRAIN)  ||
               (state == ABORT)),

        .wr_data(shake_out_data),
        .wr_valid(shake_out_valid &&
                  (state == RUN)),
        .wr_ready(fifo_wr_ready),

        .rd_data(fifo_data),
        .rd_valid(fifo_rd_valid),
        .rd_ready(sampler_in_ready &&
                  (state == RUN)),

        .count(fifo_level)
    );

    cross_rejection_sampler u_sampler (
        .clk(clk),
        .rst_n(rst_n && !sampler_abort),
        .start(state == LAUNCH),

        .field_sel(field_reg),
        .num_samples(samples_reg),

        .in_data(fifo_data),
        .in_valid(fifo_rd_valid &&
                  (state == RUN)),
        .in_ready(sampler_in_ready),

        .sample_data(sample_data),
        .sample_valid(sampler_valid),
        .sample_ready(sample_ready &&
                      (state == RUN)),

        .busy(sampler_busy),
        .done(sampler_done),
        .error(sampler_error),
        .rejected_count(rejected_count)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state          <= IDLE;
            mode_reg       <= 1'b0;
            field_reg      <= 2'd0;
            msg_len_reg    <= 16'd0;
            budget_reg     <= 16'd0;
            samples_reg    <= 16'd0;
            shake_finished <= 1'b0;
            sampler_abort  <= 1'b0;
            done           <= 1'b0;
            error          <= 1'b0;
        end else begin
            done <= 1'b0;

            if (shake_done)
                shake_finished <= 1'b1;

            case (state)

                IDLE: begin
                    sampler_abort <= 1'b0;

                    if (start) begin
                        error <= 1'b0;
                        shake_finished <= 1'b0;

                        if (field_sel == 2'b11) begin
                            error <= 1'b1;
                            done  <= 1'b1;
                        end else if (num_samples == 0) begin
                            done <= 1'b1;
                        end else if (byte_budget == 0) begin
                            error <= 1'b1;
                            done  <= 1'b1;
                        end else begin
                            mode_reg    <= mode_shake256;
                            field_reg   <= field_sel;
                            msg_len_reg <= msg_len;
                            budget_reg  <= byte_budget;
                            samples_reg <= num_samples;

                            state <= LAUNCH;
                        end
                    end
                end

                LAUNCH: begin
                    state <= RUN;
                end

                RUN: begin
                    if (sampler_done) begin
                        if (sampler_error)
                            error <= 1'b1;

                        state <= DRAIN;

                    end else if (
                        shake_finished &&
                        !fifo_rd_valid &&
                        sampler_in_ready
                    ) begin
                        error <= 1'b1;
                        sampler_abort <= 1'b1;
                        state <= ABORT;
                    end
                end

                DRAIN: begin
                    if (shake_finished || shake_done) begin
                        done  <= 1'b1;
                        state <= IDLE;
                    end
                end

                ABORT: begin
                    sampler_abort <= 1'b0;
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
