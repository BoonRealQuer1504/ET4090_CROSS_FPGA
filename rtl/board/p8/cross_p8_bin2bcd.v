// P8A.3.1: unsigned 32-bit binary to ten packed decimal digits.
// Only dashboard logic: no connection back to CROSS or JTAG.
module cross_p8_bin2bcd (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] binary,
    output reg         busy,
    output reg         done,
    output reg  [39:0] bcd,
    output wire        overflow
);
    reg [71:0] work_reg; // upper 40 bits BCD, lower 32 bits binary
    reg [5:0]  count;
    reg [71:0] adjusted;
    wire [71:0] shifted = adjusted << 1;
    integer digit;

    // The upper two decimal digits do not fit HEX7..HEX0.
    assign overflow = |bcd[39:32];

    // Add 3 to each BCD nibble >= 5 before shifting left.
    always @* begin
        adjusted = work_reg;
        for (digit = 0; digit < 10; digit = digit + 1) begin
            if (work_reg[32 + 4*digit +: 4] >= 4'd5)
                adjusted[32 + 4*digit +: 4] =
                    work_reg[32 + 4*digit +: 4] + 4'd3;
        end
    end

    // Accept start only when idle. Result stays stable until completion.
    // done is a one-clock pulse, exactly 32 clocks after acceptance.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            work_reg <= 72'd0;
            count    <= 6'd0;
            busy     <= 1'b0;
            done     <= 1'b0;
            bcd      <= 40'd0;
        end else begin
            done <= 1'b0;
            if (busy) begin
                work_reg <= shifted;
                if (count == 6'd31) begin
                    bcd   <= shifted[71:32];
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    count <= 6'd0;
                end else begin
                    count <= count + 1'b1;
                end
            end else if (start) begin
                work_reg <= {40'd0, binary};
                count    <= 6'd0;
                busy     <= 1'b1;
            end
        end
    end
endmodule
