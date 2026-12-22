// P8A.3.3: observe controller, never stall or control CROSS.
// HEX0 = least significant decimal digit, hex_n[6:0].
module cross_p8_hex_display (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire        finished,
    input  wire [31:0] cycles,
    output wire [55:0] hex_n,
    output reg         display_valid,
    output reg         display_overflow
);
    reg        pending;
    reg        queued;
    reg [31:0] queued_cycles;
    reg [31:0] display_bcd;
    wire       bcd_busy, bcd_done, bcd_overflow;
    wire [39:0] bcd_result;
    wire capture = pending && finished && !start;
    wire launch  = queued && !bcd_busy;

    cross_p8_bin2bcd converter (
        .clk(clk), .rst_n(rst_n), .start(launch),
        .binary(queued_cycles), .busy(bcd_busy), .done(bcd_done),
        .bcd(bcd_result), .overflow(bcd_overflow)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pending          <= 1'b0;
            queued           <= 1'b0;
            queued_cycles    <= 32'd0;
            display_bcd      <= 32'd0;
            display_valid    <= 1'b0;
            display_overflow <= 1'b0;
        end else begin
            // A sticky finished level must be consumed once per start.
            if (start)
                pending <= 1'b1;
            else if (capture)
                pending <= 1'b0;

            // Capture wins if a new completion arrives on launch edge.
            if (launch)
                queued <= 1'b0;
            if (capture) begin
                queued        <= 1'b1;
                queued_cycles <= cycles;
            end

            // Atomic registered display: never expose intermediate BCD.
            if (bcd_done) begin
                display_bcd      <= bcd_result[31:0];
                display_overflow <= bcd_overflow;
                display_valid    <= 1'b1;
            end
        end
    end

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : digits
            cross_p8_hex7seg decoder (
                .digit(display_bcd[4*i +: 4]),
                .blank(!display_valid), .dash(display_overflow),
                .seg_n(hex_n[7*i +: 7])
            );
        end
    endgenerate
endmodule
