// Iterative Keccak-f[1600]: 24 rounds, 1 round/clock.
module cross_keccak_f1600 (
    input  wire          clk,
    input  wire          rst_n,
    input  wire          start,
    input  wire [1599:0] state_in,
    output reg  [1599:0] state_out,
    output wire          busy,
    output reg           done,
    output reg  [4:0]    round_idx
);
    reg [1599:0] state_reg;
    reg working;
    wire [1599:0] next_state;

    cross_keccak_round u_round (
        .state_in(state_reg),
        .round_idx(round_idx),
        .state_out(next_state)
    );

    assign busy = working;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state_reg <= 1600'd0;
            state_out <= 1600'd0;
            round_idx <= 5'd0;
            working   <= 1'b0;
            done      <= 1'b0;
        end else begin
            done <= 1'b0;       // One-cycle completion pulse.

            if (!working) begin
                if (start) begin
                    state_reg <= state_in;
                    round_idx <= 5'd0;
                    working   <= 1'b1;
                end
            end else begin
                state_reg <= next_state;

                if (round_idx == 5'd23) begin
                    state_out <= next_state;
                    round_idx <= 5'd0;
                    working   <= 1'b0;
                    done      <= 1'b1;
                end else begin
                    round_idx <= round_idx + 5'd1;
                end
            end
        end
    end
endmodule
