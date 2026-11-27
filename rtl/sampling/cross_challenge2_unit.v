module cross_challenge2_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

    input  wire        mode_shake256,
    input  wire [15:0] msg_len,
    input  wire [9:0]  length_t,
    input  wire [9:0]  weight_w,
    input  wire [15:0] byte_budget,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire        out_bit,
    output wire [9:0]  out_index,
    output wire        out_valid,
    input  wire        out_ready,

    output reg         busy,
    output reg         done,
    output reg         error
);

    wire [15:0] t16 = {6'd0, length_t};
    wire [15:0] dsc = t16 + (t16 << 1);

    wire invalid =
        (length_t == 0) ||
        (length_t > 10'd832) ||
        (weight_w > length_t) ||
        (msg_len > 16'd65533);

    wire launch = start && !busy && !invalid;

    wire shake_in_ready;
    wire [7:0] shake_out_data;
    wire shake_out_valid, shake_out_ready;
    wire shake_busy, shake_done, shake_error;

    wire sampler_busy, sampler_done, sampler_error;
    wire sampler_out_valid;

    reg shake_done_seen;
    reg sampler_done_seen;
    reg failed;

    assign in_ready = busy && shake_in_ready;

    assign out_valid = busy && sampler_out_valid;

    cross_shake_dsc u_shake_dsc (
        .clk(clk),
        .rst_n(rst_n),
        .start(launch),

        .mode_shake256(mode_shake256),
        .msg_len(msg_len),
        .out_len(byte_budget),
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

    cross_fixed_weight_sampler u_sampler (
        .clk(clk),
        .rst_n(rst_n),
        .start(launch),

        .length_t(length_t),
        .weight_w(weight_w),
        .byte_budget(byte_budget),

        .in_data(shake_out_data),
        .in_valid(shake_out_valid && busy),
        .in_ready(shake_out_ready),

        .out_bit(out_bit),
        .out_index(out_index),
        .out_valid(sampler_out_valid),
        .out_ready(out_ready && busy),

        .busy(sampler_busy),
        .done(sampler_done),
        .error(sampler_error)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            busy  <= 1'b0;
            done  <= 1'b0;
            error <= 1'b0;

            shake_done_seen   <= 1'b0;
            sampler_done_seen <= 1'b0;
            failed <= 1'b0;

        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            if (!busy) begin
                if (start) begin
                    if (invalid) begin
                        done  <= 1'b1;
                        error <= 1'b1;

                    end else begin
                        busy <= 1'b1;
                        shake_done_seen   <= 1'b0;
                        sampler_done_seen <= 1'b0;
                        failed <= 1'b0;
                    end
                end

            end else begin
                if (shake_done)
                    shake_done_seen <= 1'b1;

                if (sampler_done)
                    sampler_done_seen <= 1'b1;

                if (shake_error || sampler_error)
                    failed <= 1'b1;

                if ((shake_done_seen || shake_done) &&
                    (sampler_done_seen || sampler_done)) begin

                    busy <= 1'b0;
                    done <= 1'b1;

                    error <= failed ||
                             shake_error ||
                             sampler_error;
                end
            end
        end
    end
endmodule
