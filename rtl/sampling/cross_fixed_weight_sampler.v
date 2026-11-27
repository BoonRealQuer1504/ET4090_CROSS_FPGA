module cross_fixed_weight_sampler (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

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

    output wire        busy,
    output reg         done,
    output reg         error
);

    localparam IDLE       = 4'd0;
    localparam INIT       = 4'd1;
    localparam DRAW       = 4'd2;
    localparam READ_CURR  = 4'd3;
    localparam READ_DEST  = 4'd4;
    localparam WRITE_CURR = 4'd5;
    localparam WRITE_DEST = 4'd6;
    localparam DRAIN      = 4'd7;
    localparam READ_OUT   = 4'd8;
    localparam EMIT       = 4'd9;

    reg [3:0] state;

    reg [9:0] t_reg, w_reg;
    reg [9:0] init_idx;
    reg [9:0] curr, dest;
    reg [9:0] out_idx;

    reg [15:0] bytes_left;
    reg [17:0] bit_buf;
    reg [4:0]  bit_count;

    reg curr_value;

    // Synchronous single-port memory.
    reg mem [0:1023];

    reg [9:0] ram_addr;
    reg ram_we, ram_re;
    reg ram_d;
    reg ram_q;

    always @(posedge clk) begin
        if (ram_we)
            mem[ram_addr] <= ram_d;
        else if (ram_re)
            ram_q <= mem[ram_addr];
    end

    function [3:0] bits_needed;
        input [9:0] value;
        integer i;
        begin
            bits_needed = 4'd0;

            for (i = 0; i < 10; i = i + 1)
                if (value[i])
                    bits_needed = i + 1;
        end
    endfunction

    wire [9:0] limit = t_reg - curr;
    wire [3:0] width = bits_needed(limit - 10'd1);

    wire [10:0] mask =
        (11'd1 << width) - 11'd1;

    wire [9:0] candidate =
        bit_buf[9:0] & mask[9:0];

    wire reject_candidate =
        (state == DRAW) &&
        (bit_count >= width) &&
        (candidate >= limit);

    assign busy = (state != IDLE);

    assign in_ready =
        (bytes_left != 0) &&
        (
            ((state == DRAW) &&
             (bit_count < width)) ||
            (state == DRAIN)
        );

    assign out_bit   = ram_q;
    assign out_index = out_idx;
    assign out_valid = (state == EMIT);

    // RAM access controller.
    always @(*) begin
        ram_addr = 10'd0;
        ram_we   = 1'b0;
        ram_re   = 1'b0;
        ram_d    = 1'b0;

        case (state)
            INIT: begin
                ram_addr = init_idx;
                ram_we   = 1'b1;
                ram_d    = (init_idx < w_reg);
            end

            READ_CURR: begin
                ram_addr = curr;
                ram_re   = 1'b1;
            end

            READ_DEST: begin
                ram_addr = dest;
                ram_re   = 1'b1;
            end

            WRITE_CURR: begin
                ram_addr = curr;
                ram_we   = 1'b1;
                ram_d    = ram_q;
            end

            WRITE_DEST: begin
                ram_addr = dest;
                ram_we   = 1'b1;
                ram_d    = curr_value;
            end

            READ_OUT: begin
                ram_addr = out_idx;
                ram_re   = 1'b1;
            end

            default: begin
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            t_reg      <= 10'd0;
            w_reg      <= 10'd0;
            init_idx   <= 10'd0;
            curr       <= 10'd0;
            dest       <= 10'd0;
            out_idx    <= 10'd0;
            bytes_left <= 16'd0;
            bit_buf    <= 18'd0;
            bit_count  <= 5'd0;
            curr_value <= 1'b0;

            done  <= 1'b0;
            error <= 1'b0;

        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            case (state)
                IDLE: begin
                    if (start) begin

                        if (length_t == 0 ||
                            length_t > 10'd832 ||
                            weight_w > length_t) begin

                            done  <= 1'b1;
                            error <= 1'b1;

                        end else begin
                            t_reg <= length_t;
                            w_reg <= weight_w;

                            init_idx <= 10'd0;
                            curr     <= 10'd0;
                            dest     <= 10'd0;
                            out_idx  <= 10'd0;

                            bytes_left <= byte_budget;
                            bit_buf    <= 18'd0;
                            bit_count  <= 5'd0;

                            state <= INIT;
                        end
                    end
                end

                INIT: begin
                    // RAM initializes to 1^w || 0^(t-w).
                    if (init_idx == t_reg - 10'd1) begin
                        if (t_reg == 10'd1)
                            state <= DRAIN;
                        else
                            state <= DRAW;
                    end else begin
                        init_idx <= init_idx + 10'd1;
                    end
                end

                DRAW: begin
                    if (bit_count >= width) begin

                        bit_buf   <= bit_buf >> width;
                        bit_count <= bit_count - width;

                        if (candidate < limit) begin
                            dest  <= curr + candidate;
                            state <= READ_CURR;
                        end

                    end else if (bytes_left == 0) begin
                        // Insufficient randomness.
                        done  <= 1'b1;
                        error <= 1'b1;
                        state <= IDLE;

                    end else if (in_valid && in_ready) begin
                        bit_buf <= bit_buf |
                                   ({10'd0, in_data}
                                    << bit_count);

                        bit_count  <= bit_count + 5'd8;
                        bytes_left <= bytes_left - 16'd1;
                    end
                end

                READ_CURR: begin
                    state <= READ_DEST;
                end

                READ_DEST: begin
                    curr_value <= ram_q;
                    state <= WRITE_CURR;
                end

                WRITE_CURR: begin
                    state <= WRITE_DEST;
                end

                WRITE_DEST: begin
                    curr <= curr + 10'd1;

                    if (curr == t_reg - 10'd2)
                        state <= DRAIN;
                    else
                        state <= DRAW;
                end

                DRAIN: begin
                    bit_buf   <= 18'd0;
                    bit_count <= 5'd0;

                    if (bytes_left == 0) begin
                        out_idx <= 10'd0;
                        state   <= READ_OUT;

                    end else if (in_valid && in_ready) begin
                        bytes_left <= bytes_left - 16'd1;
                    end
                end

                READ_OUT: begin
                    state <= EMIT;
                end

                EMIT: begin
                    if (out_valid && out_ready) begin

                        if (out_idx == t_reg - 10'd1) begin
                            done  <= 1'b1;
                            state <= IDLE;
                        end else begin
                            out_idx <= out_idx + 10'd1;
                            state   <= READ_OUT;
                        end
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
