module cross_mod7 (
    input  wire [5:0] x,
    output wire [2:0] y
);

    wire [3:0] fold1;
    wire [3:0] fold2;
    wire [3:0] reduced;

    // First Mersenne fold
    assign fold1 = {1'b0, x[5:3]}
                 + {1'b0, x[2:0]};

    // Second Mersenne fold
    assign fold2 = {3'b000, fold1[3]}
                 + {1'b0, fold1[2:0]};

    // Conditional subtraction
    assign reduced = (fold2 >= 4'd7)
                   ? (fold2 - 4'd7)
                   : fold2;

    assign y = reduced[2:0];

endmodule
