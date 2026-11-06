module cross_mod127 (
    input  wire [13:0] x,
    output wire [6:0]  y
);

    wire [7:0] fold1;
    wire [7:0] fold2;
    wire [7:0] reduced;

    // 127 = 2^7 - 1
    // Therefore 2^7 = 1 (mod 127).

    // First fold: hi + lo
    assign fold1 = {1'b0, x[13:7]}
                 + {1'b0, x[6:0]};

    // Second fold
    assign fold2 = {7'b0, fold1[7]}
                 + {1'b0, fold1[6:0]};

    // Conditional subtraction
    assign reduced = (fold2 >= 8'd127)
                   ? (fold2 - 8'd127)
                   : fold2;

    assign y = reduced[6:0];

endmodule
