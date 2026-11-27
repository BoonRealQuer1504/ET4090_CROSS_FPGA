module cross_sample_unit_v22 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

    input  wire        mode_shake256,
    input  wire [15:0] msg_len,
    input  wire [15:0] dsc,

    input  wire [1:0]  field0,
    input  wire        nonzero0,
    input  wire [15:0] count0,
    input  wire [15:0] budget0,

    input  wire [1:0]  field1,
    input  wire        nonzero1,
    input  wire [15:0] count1,
    input  wire [15:0] budget1,

    input  wire [15:0] tail_len,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire [8:0]  sample_data,
    output wire        sample_valid,
    input  wire        sample_ready,
    output wire        sample_segment,

    output wire [7:0]  tail_data,
    output wire        tail_valid,
    input  wire        tail_ready,

    output wire        busy,
    output reg         done,
    output reg         error
);

    localparam IDLE      = 3'd0;
    localparam START0    = 3'd1;
    localparam RUN0      = 3'd2;
    localparam START1    = 3'd3;
    localparam RUN1      = 3'd4;
    localparam TAIL      = 3'd5;
    localparam WAIT_DONE = 3'd6;

    reg [2:0] state;

    reg [1:0] field0_reg, field1_reg;
    reg       nz0_reg, nz1_reg;

    reg [15:0] count0_reg, count1_reg;
    reg [15:0] budget0_reg, budget1_reg;
    reg [15:0] tail_remaining;

    reg failed;
    reg shake_done_seen;

    wire [17:0] total_len;

    assign total_len =
        {2'b00, budget0} +
        {2'b00, budget1} +
        {2'b00, tail_len};

    wire bad_config =
        (field0 == 2'b11) ||
        (field1 == 2'b11) ||
        (msg_len > 16'd65533) ||
        (total_len > 18'd65535);

    wire shake_start =
        (state == IDLE) && start && !bad_config;

    wire shake_in_ready;
    wire [7:0] shake_out_data;
    wire shake_out_valid;
    wire shake_out_ready;
    wire shake_busy, shake_done, shake_error;

    assign busy = (state != IDLE);

    assign in_ready = busy && shake_in_ready;

    cross_shake_dsc u_shake_dsc (
        .clk(clk),
        .rst_n(rst_n),
        .start(shake_start),
        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .out_len(total_len[15:0]),
        .dsc(dsc),
        .in_data(in_data),
        .in_valid(in_valid && busy),
        .in_ready(shake_in_ready),
        .out_data(shake_out_data),
        .out_valid(shake_out_valid),
        .out_ready(shake_out_ready),
        .busy(shake_busy),
        .done(shake_done),
        .error(shake_error)
    );

    wire running =
        (state == RUN0) || (state == RUN1);

    wire select_second =
        (state == START1) || (state == RUN1);

    wire sampler_start =
        (state == START0) || (state == START1);

    wire sampler_in_valid =
        running && shake_out_valid;

    wire sampler_in_ready;
    wire sampler_out_valid;
    wire sampler_busy, sampler_done, sampler_error;

    cross_fixed_sampler u_sampler (
        .clk(clk),
        .rst_n(rst_n),
        .start(sampler_start),

        .field_sel(select_second ?
                   field1_reg : field0_reg),

        .nonzero(select_second ?
                 nz1_reg : nz0_reg),

        .sample_count(select_second ?
                      count1_reg : count0_reg),

        .byte_budget(select_second ?
                     budget1_reg : budget0_reg),

        .in_data(shake_out_data),
        .in_valid(sampler_in_valid),
        .in_ready(sampler_in_ready),

        .out_data(sample_data),
        .out_valid(sampler_out_valid),
        .out_ready(running && sample_ready),

        .busy(sampler_busy),
        .done(sampler_done),
        .error(sampler_error)
    );

    assign sample_valid =
        running && sampler_out_valid;

    assign sample_segment = (state == RUN1);

    assign tail_data = shake_out_data;

    assign tail_valid =
        (state == TAIL) &&
        (tail_remaining != 0) &&
        shake_out_valid;

    assign shake_out_ready =
        running ? sampler_in_ready :
        (state == TAIL && tail_remaining != 0) ?
        tail_ready : 1'b0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= IDLE;
            field0_reg      <= 2'd0;
            field1_reg      <= 2'd0;
            nz0_reg         <= 1'b0;
            nz1_reg         <= 1'b0;
            count0_reg      <= 16'd0;
            count1_reg      <= 16'd0;
            budget0_reg     <= 16'd0;
            budget1_reg     <= 16'd0;
            tail_remaining  <= 16'd0;
            failed          <= 1'b0;
            shake_done_seen <= 1'b0;
            done            <= 1'b0;
            error           <= 1'b0;

        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            if (busy && shake_done)
                shake_done_seen <= 1'b1;

            if (busy && shake_error)
                failed <= 1'b1;

            case (state)
                IDLE: begin
                    if (start) begin
                        if (bad_config) begin
                            done  <= 1'b1;
                            error <= 1'b1;
                        end else begin
                            field0_reg  <= field0;
                            field1_reg  <= field1;
                            nz0_reg     <= nonzero0;
                            nz1_reg     <= nonzero1;

                            count0_reg  <= count0;
                            count1_reg  <= count1;
                            budget0_reg <= budget0;
                            budget1_reg <= budget1;

                            tail_remaining <= tail_len;

                            failed          <= 1'b0;
                            shake_done_seen <= 1'b0;
                            state           <= START0;
                        end
                    end
                end

                START0: state <= RUN0;

                RUN0: begin
                    if (sampler_done) begin
                        if (sampler_error)
                            failed <= 1'b1;

                        state <= START1;
                    end
                end

                START1: state <= RUN1;

                RUN1: begin
                    if (sampler_done) begin
                        if (sampler_error)
                            failed <= 1'b1;

                        if (tail_remaining == 0)
                            state <= WAIT_DONE;
                        else
                            state <= TAIL;
                    end
                end

                TAIL: begin
                    if (tail_valid && tail_ready) begin
                        tail_remaining <=
                            tail_remaining - 16'd1;

                        if (tail_remaining == 16'd1)
                            state <= WAIT_DONE;
                    end
                end

                WAIT_DONE: begin
                    if (shake_done_seen || shake_done) begin
                        done  <= 1'b1;
                        error <= failed || shake_error;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
