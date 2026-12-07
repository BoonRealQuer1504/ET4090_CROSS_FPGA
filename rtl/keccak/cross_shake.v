// P3.4 - SHAKE128/SHAKE256 byte-streaming sponge controller.
// Baseline architecture using the iterative Keccak-f[1600] core.
// Verilog-2001.

module cross_shake #(parameter MSG_W=16) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire        mode_shake256,

    input  wire [MSG_W-1:0] msg_len,
    input  wire [15:0] out_len,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire [7:0]  out_data,
    output wire        out_valid,
    input  wire        out_ready,

    output wire        busy,
    output reg         done
);

    localparam S_IDLE     = 3'd0;
    localparam S_ABSORB   = 3'd1;
    localparam S_PAD      = 3'd2;
    localparam S_KSTART   = 3'd3;
    localparam S_KWAIT    = 3'd4;
    localparam S_SQUEEZE  = 3'd5;

    localparam P_ABSORB   = 2'd0;
    localparam P_FINAL    = 2'd1;
    localparam P_SQUEEZE  = 2'd2;

    reg [2:0] phase;
    reg [1:0] perm_purpose;

    reg mode_reg;
    reg [MSG_W-1:0] msg_remaining;
    reg [15:0] out_remaining;

    reg [7:0] absorb_pos;
    reg [7:0] squeeze_pos;

    reg [1599:0] sponge_state;

    wire [7:0] rate_bytes;
    assign rate_bytes = mode_reg ? 8'd136 : 8'd168;

    wire [1599:0] core_state_out;
    wire core_busy;
    wire core_done;
    wire [4:0] core_round_idx;

    wire core_start = (phase == S_KSTART);

    cross_keccak_f1600 u_keccak (
        .clk(clk),
        .rst_n(rst_n),
        .start(core_start),
        .state_in(sponge_state),
        .state_out(core_state_out),
        .busy(core_busy),
        .done(core_done),
        .round_idx(core_round_idx)
    );

    assign busy = (phase != S_IDLE);

    assign in_ready =
        (phase == S_ABSORB) && (msg_remaining != 0);

    assign out_valid =
        (phase == S_SQUEEZE) && (out_remaining != 0);

    assign out_data = out_valid
        ? sponge_state[8*squeeze_pos +: 8]
        : 8'd0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase          <= S_IDLE;
            perm_purpose   <= P_ABSORB;

            mode_reg       <= 1'b0;
            msg_remaining  <= 16'd0;
            out_remaining  <= 16'd0;

            absorb_pos     <= 8'd0;
            squeeze_pos    <= 8'd0;

            sponge_state   <= 1600'd0;
            done           <= 1'b0;
        end else begin
            // Completion is normally a one-clock pulse.
            done <= 1'b0;

            case (phase)

                S_IDLE: begin
                    if (start) begin
                        mode_reg      <= mode_shake256;
                        msg_remaining <= msg_len;
                        out_remaining <= out_len;

                        absorb_pos    <= 8'd0;
                        squeeze_pos   <= 8'd0;
                        sponge_state  <= 1600'd0;

                        if (msg_len == 0)
                            phase <= S_PAD;
                        else
                            phase <= S_ABSORB;
                    end
                end

                S_ABSORB: begin
                    if (in_valid && in_ready) begin

                        // Absorb one input byte using XOR.
                        sponge_state[8*absorb_pos +: 8] <=
                            sponge_state[8*absorb_pos +: 8]
                            ^ in_data;

                        msg_remaining <= msg_remaining - 1'b1;

                        if (absorb_pos == rate_bytes - 1'b1) begin
                            // A full data block needs permutation.
                            absorb_pos   <= 8'd0;
                            perm_purpose <= P_ABSORB;
                            phase        <= S_KSTART;

                        end else begin
                            absorb_pos <= absorb_pos + 1'b1;

                            if (msg_remaining == 16'd1)
                                phase <= S_PAD;
                        end
                    end
                end

                S_PAD: begin
                    // Byte-aligned SHAKE padding:
                    // XOR 0x1F at the current position,
                    // XOR 0x80 at the last byte of the rate.

                    if (absorb_pos == rate_bytes - 1'b1) begin
                        sponge_state[8*absorb_pos +: 8] <=
                            sponge_state[8*absorb_pos +: 8]
                            ^ 8'h9F;
                    end else begin
                        sponge_state[8*absorb_pos +: 8] <=
                            sponge_state[8*absorb_pos +: 8]
                            ^ 8'h1F;

                        sponge_state[8*(rate_bytes-1'b1) +: 8] <=
                            sponge_state[8*(rate_bytes-1'b1) +: 8]
                            ^ 8'h80;
                    end

                    perm_purpose <= P_FINAL;
                    phase <= S_KSTART;
                end

                S_KSTART: begin
                    // Keccak core samples sponge_state on this edge.
                    phase <= S_KWAIT;
                end

                S_KWAIT: begin
                    if (core_done) begin
                        sponge_state <= core_state_out;

                        if (perm_purpose == P_ABSORB) begin
                            if (msg_remaining == 0)
                                phase <= S_PAD;
                            else
                                phase <= S_ABSORB;

                        end else if (perm_purpose == P_FINAL) begin
                            squeeze_pos <= 8'd0;

                            if (out_remaining == 0) begin
                                done  <= 1'b1;
                                phase <= S_IDLE;
                            end else begin
                                phase <= S_SQUEEZE;
                            end

                        end else begin
                            // Extra permutation for more output.
                            phase <= S_SQUEEZE;
                        end
                    end
                end

                S_SQUEEZE: begin
                    if (out_valid && out_ready) begin
                        out_remaining <= out_remaining - 1'b1;

                        if (out_remaining == 16'd1) begin
                            done  <= 1'b1;
                            phase <= S_IDLE;

                        end else if (squeeze_pos == rate_bytes - 1'b1) begin
                            squeeze_pos  <= 8'd0;
                            perm_purpose <= P_SQUEEZE;
                            phase        <= S_KSTART;

                        end else begin
                            squeeze_pos <= squeeze_pos + 1'b1;
                        end
                    end
                end

                default: phase <= S_IDLE;
            endcase
        end
    end

endmodule
