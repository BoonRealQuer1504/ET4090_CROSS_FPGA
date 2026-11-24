// P3.5 - Sequential rejection sampler.
// Verilog-2001; LSB-first bit extraction within SHAKE bytes.

module cross_rejection_sampler (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [1:0]  field_sel,
    input  wire [15:0] num_samples,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output reg  [8:0]  sample_data,
    output wire        sample_valid,
    input  wire        sample_ready,

    output wire        busy,
    output reg         done,
    output reg         error,
    output reg  [15:0] rejected_count
);

    localparam ST_IDLE  = 2'd0;
    localparam ST_FILL  = 2'd1;
    localparam ST_CHECK = 2'd2;
    localparam ST_SEND  = 2'd3;

    reg [1:0] state;
    reg [1:0] field_reg;
    reg [15:0] samples_remaining;

    reg [15:0] bit_buffer;
    reg [4:0]  buffered_bits;

    wire [3:0] sample_bits;
    wire [8:0] modulus;
    wire [8:0] candidate;
    wire [8:0] candidate_mask;

    assign sample_bits =
        (field_reg == 2'b00) ? 4'd3 :
        (field_reg == 2'b01) ? 4'd7 :
                              4'd9;

    assign modulus =
        (field_reg == 2'b00) ? 9'd7 :
        (field_reg == 2'b01) ? 9'd127 :
                              9'd509;

    assign candidate_mask =
        (field_reg == 2'b00) ? 9'h007 :
        (field_reg == 2'b01) ? 9'h07F :
                              9'h1FF;

    assign candidate = bit_buffer[8:0] & candidate_mask;

    assign in_ready = (state == ST_FILL);
    assign sample_valid = (state == ST_SEND);
    assign busy = (state != ST_IDLE);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state             <= ST_IDLE;
            field_reg         <= 2'b00;
            samples_remaining <= 16'd0;
            bit_buffer        <= 16'd0;
            buffered_bits     <= 5'd0;
            sample_data       <= 9'd0;
            rejected_count    <= 16'd0;
            done              <= 1'b0;
            error             <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)

                ST_IDLE: begin
                    if (start) begin
                        field_reg         <= field_sel;
                        samples_remaining <= num_samples;
                        bit_buffer        <= 16'd0;
                        buffered_bits     <= 5'd0;
                        sample_data       <= 9'd0;
                        rejected_count    <= 16'd0;
                        error             <= 1'b0;

                        if (field_sel == 2'b11) begin
                            error <= 1'b1;
                            done  <= 1'b1;
                        end else if (num_samples == 16'd0) begin
                            done <= 1'b1;
                        end else begin
                            state <= ST_FILL;
                        end
                    end
                end

                ST_FILL: begin
                    if (in_valid && in_ready) begin
                        // Append byte above remaining low-order bits.
                        bit_buffer <= bit_buffer |
                            ({8'd0, in_data} << buffered_bits);

                        buffered_bits <= buffered_bits + 5'd8;
                        state <= ST_CHECK;
                    end
                end

                ST_CHECK: begin
                    if (buffered_bits < sample_bits) begin
                        state <= ST_FILL;
                    end else begin
                        // Consume every candidate, including rejects.
                        bit_buffer <= bit_buffer >> sample_bits;
                        buffered_bits <= buffered_bits - sample_bits;

                        if (candidate < modulus) begin
                            sample_data <= candidate;
                            state <= ST_SEND;
                        end else begin
                            rejected_count <= rejected_count + 16'd1;
                            state <= ST_CHECK;
                        end
                    end
                end

                ST_SEND: begin
                    // Hold output stable while sample_ready is low.
                    if (sample_valid && sample_ready) begin
                        samples_remaining <= samples_remaining - 16'd1;

                        if (samples_remaining == 16'd1) begin
                            done  <= 1'b1;
                            state <= ST_IDLE;
                        end else begin
                            state <= ST_CHECK;
                        end
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end
endmodule
