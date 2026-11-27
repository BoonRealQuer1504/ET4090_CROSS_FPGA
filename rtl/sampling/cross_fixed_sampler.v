module cross_fixed_sampler (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

    input  wire [1:0]  field_sel,
    input  wire        nonzero,
    input  wire [15:0] sample_count,
    input  wire [15:0] byte_budget,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire [8:0]  out_data,
    output wire        out_valid,
    input  wire        out_ready,

    output reg         busy,
    output reg         done,
    output reg         error
);

    reg [15:0] bit_buf;
    reg [4:0]  bit_count;

    reg [3:0]  width;
    reg [8:0]  accept_limit;
    reg        nonzero_reg;

    reg [15:0] samples_left;
    reg [15:0] bytes_left;

    wire [8:0] candidate;

    assign candidate =
        (width == 4'd3) ? {6'd0, bit_buf[2:0]} :
        (width == 4'd7) ? {2'd0, bit_buf[6:0]} :
                          bit_buf[8:0];

    assign in_ready =
        busy &&
        (bytes_left != 0) &&
        ((samples_left == 0) || (bit_count < width));

    assign out_valid =
        busy &&
        (samples_left != 0) &&
        (bit_count >= width) &&
        (candidate < accept_limit);

    assign out_data =
        candidate + (nonzero_reg ? 9'd1 : 9'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bit_buf      <= 16'd0;
            bit_count    <= 5'd0;
            width        <= 4'd0;
            accept_limit <= 9'd0;
            nonzero_reg  <= 1'b0;
            samples_left <= 16'd0;
            bytes_left   <= 16'd0;
            busy         <= 1'b0;
            done         <= 1'b0;
            error        <= 1'b0;

        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            if (!busy) begin
                if (start) begin
                    if (field_sel == 2'b11) begin
                        done  <= 1'b1;
                        error <= 1'b1;
                    end else begin
                        bit_buf      <= 16'd0;
                        bit_count    <= 5'd0;
                        samples_left <= sample_count;
                        bytes_left   <= byte_budget;
                        nonzero_reg  <= nonzero;
                        busy         <= 1'b1;

                        case (field_sel)
                            2'b00: begin
                                width <= 4'd3;
                                accept_limit <= nonzero ?
                                    9'd6 : 9'd7;
                            end

                            2'b01: begin
                                width <= 4'd7;
                                accept_limit <= nonzero ?
                                    9'd126 : 9'd127;
                            end

                            2'b10: begin
                                width <= 4'd9;
                                accept_limit <= nonzero ?
                                    9'd508 : 9'd509;
                            end

                            default: begin
                                width <= 4'd0;
                                accept_limit <= 9'd0;
                            end
                        endcase
                    end
                end

            end else if (samples_left == 0) begin

                // Drain unused randomness.
                bit_buf   <= 16'd0;
                bit_count <= 5'd0;

                if (bytes_left == 0) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end else if (in_valid && in_ready) begin
                    bytes_left <= bytes_left - 16'd1;
                end

            end else if (bit_count >= width) begin

                // Rejected candidate.
                if (candidate >= accept_limit) begin
                    bit_buf   <= bit_buf >> width;
                    bit_count <= bit_count - width;

                // Accepted candidate.
                end else if (out_valid && out_ready) begin
                    bit_buf      <= bit_buf >> width;
                    bit_count    <= bit_count - width;
                    samples_left <= samples_left - 16'd1;
                end

            end else if (bytes_left == 0) begin

                // Not enough randomness.
                busy  <= 1'b0;
                done  <= 1'b1;
                error <= 1'b1;

            end else if (in_valid && in_ready) begin

                // Append a byte in LSB-first order.
                bit_buf <= bit_buf |
                           ({8'd0, in_data} << bit_count);

                bit_count  <= bit_count + 5'd8;
                bytes_left <= bytes_left - 16'd1;
            end
        end
    end
endmodule
