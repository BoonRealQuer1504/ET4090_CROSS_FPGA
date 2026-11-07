module cross_mod509 (
    input  wire [17:0] x,
    output wire [8:0]  y
);

    wire [8:0] hi;
    wire [8:0] lo;

    wire [10:0] fold1;
    wire [9:0]  fold2;
    wire [9:0]  reduced;

    assign hi = x[17:9];
    assign lo = x[8:0];

    // First Crandall fold: 3*hi + lo
    assign fold1 = ({2'b00, hi} << 1)
                 + {2'b00, hi}
                 + {2'b00, lo};

    // Second fold: 3*upper + lower
    assign fold2 = ({8'b0, fold1[10:9]} << 1)
                 + {8'b0, fold1[10:9]}
                 + {1'b0, fold1[8:0]};

    // Final conditional subtraction
    assign reduced = (fold2 >= 10'd509)
                   ? (fold2 - 10'd509)
                   : fold2;

    assign y = reduced[8:0];

endmodule
