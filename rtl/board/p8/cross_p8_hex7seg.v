// DE2-115: segment[0]=a (top), segment[6]=g (middle).
// Common anode: 0 lights a segment. Decimal digits only.
module cross_p8_hex7seg (
    input  wire [3:0] digit,
    input  wire       blank,
    input  wire       dash,
    output reg  [6:0] seg_n
);
    always @* begin
        if (blank)
            seg_n = 7'b1111111;
        else if (dash)
            seg_n = 7'b0111111;
        else begin
            case (digit) // bit order: g f e d c b a
                4'd0: seg_n = 7'b1000000;
                4'd1: seg_n = 7'b1111001;
                4'd2: seg_n = 7'b0100100;
                4'd3: seg_n = 7'b0110000;
                4'd4: seg_n = 7'b0011001;
                4'd5: seg_n = 7'b0010010;
                4'd6: seg_n = 7'b0000010;
                4'd7: seg_n = 7'b1111000;
                4'd8: seg_n = 7'b0000000;
                4'd9: seg_n = 7'b0010000;
                default: seg_n = 7'b0111111; // invalid BCD
            endcase
        end
    end
endmodule
