// One combinational Keccak-f[1600] round (Verilog-2001).
// Lane A[x,y] is stored at state_in[64*(x+5*y) +: 64].
module cross_keccak_round (
    input  wire [1599:0] state_in, // Input 1600 bit
    input  wire [4:0]    round_idx, // 24 round 0->23
    output reg  [1599:0] state_out // Output 1600 bit
);
    reg [63:0] a [0:24];
    reg [63:0] c [0:4];
    reg [63:0] d [0:4];
    reg [63:0] t [0:24];
    reg [63:0] b [0:24];
    reg [63:0] z [0:24];
    integer x, y, i;

    function [63:0] rotl64;  // left shift n bit of v (v>>64)
        input [63:0] v;
        input integer n;
        begin
            if (n == 0) rotl64 = v;
            else        rotl64 = (v << n) | (v >> (64 - n));
        end
    endfunction

    function integer rho_offset;  // RHO offset ROM dictionary 
        input integer idx;
        begin
            case (idx)
                 0: rho_offset =  0;  1: rho_offset =  1;
                 2: rho_offset = 62;  3: rho_offset = 28;
                 4: rho_offset = 27;  5: rho_offset = 36;
                 6: rho_offset = 44;  7: rho_offset =  6;
                 8: rho_offset = 55;  9: rho_offset = 20;
                10: rho_offset =  3; 11: rho_offset = 10;
                12: rho_offset = 43; 13: rho_offset = 25;
                14: rho_offset = 39; 15: rho_offset = 41;
                16: rho_offset = 45; 17: rho_offset = 15;
                18: rho_offset = 21; 19: rho_offset =  8;
                20: rho_offset = 18; 21: rho_offset =  2;
                22: rho_offset = 61; 23: rho_offset = 56;
                24: rho_offset = 14;
                default: rho_offset = 0;
            endcase
        end
    endfunction

    function [63:0] round_constant;   // 64bit round constant
        input [4:0] r;
        begin
            case (r)
                 0: round_constant = 64'h0000000000000001;
                 1: round_constant = 64'h0000000000008082;
                 2: round_constant = 64'h800000000000808A;
                 3: round_constant = 64'h8000000080008000;
                 4: round_constant = 64'h000000000000808B;
                 5: round_constant = 64'h0000000080000001;
                 6: round_constant = 64'h8000000080008081;
                 7: round_constant = 64'h8000000000008009;
                 8: round_constant = 64'h000000000000008A;
                 9: round_constant = 64'h0000000000000088;
                10: round_constant = 64'h0000000080008009;
                11: round_constant = 64'h000000008000000A;
                12: round_constant = 64'h000000008000808B;
                13: round_constant = 64'h800000000000008B;
                14: round_constant = 64'h8000000000008089;
                15: round_constant = 64'h8000000000008003;
                16: round_constant = 64'h8000000000008002;
                17: round_constant = 64'h8000000000000080;
                18: round_constant = 64'h000000000000800A;
                19: round_constant = 64'h800000008000000A;
                20: round_constant = 64'h8000000080008081;
                21: round_constant = 64'h8000000000008080;
                22: round_constant = 64'h0000000080000001;
                23: round_constant = 64'h8000000080008008;
                default: round_constant = 64'h0;
            endcase
        end
    endfunction

    always @(*) begin
        for (i = 0; i < 25; i = i + 1)
            a[i] = state_in[64*i +: 64]; // 1600 bit to 25 reg 64 bit

        // Theta: parity of each column.
        for (x = 0; x < 5; x = x + 1)
            c[x] = a[x] ^ a[x+5] ^ a[x+10]
                 ^ a[x+15] ^ a[x+20];

        for (x = 0; x < 5; x = x + 1)
            d[x] = c[(x+4)%5]
                 ^ rotl64(c[(x+1)%5], 1);

        for (y = 0; y < 5; y = y + 1)
            for (x = 0; x < 5; x = x + 1)
                t[x+5*y] = a[x+5*y] ^ d[x];

        // Rho + Pi: rotate and permute lanes.
        for (y = 0; y < 5; y = y + 1)
            for (x = 0; x < 5; x = x + 1)
                b[y+5*((2*x+3*y)%5)] =
                    rotl64(t[x+5*y], rho_offset(x+5*y));

        // Chi: nonlinear row transformation.
        for (y = 0; y < 5; y = y + 1)
            for (x = 0; x < 5; x = x + 1)
                z[x+5*y] = b[x+5*y] ^
                    ((~b[((x+1)%5)+5*y])
                    & b[((x+2)%5)+5*y]);

        // Iota: inject the round constant.
        z[0] = z[0] ^ round_constant(round_idx);

        for (i = 0; i < 25; i = i + 1)
            state_out[64*i +: 64] = z[i];
    end
endmodule
