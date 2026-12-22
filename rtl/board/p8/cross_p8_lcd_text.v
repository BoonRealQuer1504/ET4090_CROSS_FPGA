// P8A.4.2: render a snapshot of two 16-character LCD rows.
// Byte order: line[127:120] is the leftmost character.
// A frame is accepted only on frame_valid && frame_ready.
module cross_p8_lcd_text (
    input wire clk, rst_n,
    input wire init_done,
    input wire frame_valid,
    input wire [127:0] line1, line2,
    output wire frame_ready, frame_busy,
    output reg frame_done,
    output wire tx_valid,
    output reg tx_rs,
    output reg [7:0] tx_data,
    input wire tx_ready, tx_done
);
    localparam [1:0] IDLE=0, SEND=1, WAIT_DONE=2;
    reg [1:0] state;
    reg [5:0] byte_index;
    reg [127:0] row1_shift, row2_shift;

    assign frame_ready = rst_n && init_done && (state == IDLE);
    assign frame_busy = rst_n && (state != IDLE);
    assign tx_valid = rst_n && (state == SEND);

    // Frame = command 80, 16 data bytes, command C0, 16 data bytes.
    always @* begin
        tx_rs = 1'b0;
        tx_data = 8'h80;
        if (byte_index == 6'd17)
            tx_data = 8'hc0;
        else if (byte_index >= 6'd1 && byte_index <= 6'd16) begin
            tx_rs = 1'b1;
            tx_data = row1_shift[127:120];
        end else if (byte_index >= 6'd18 && byte_index <= 6'd33) begin
            tx_rs = 1'b1;
            tx_data = row2_shift[127:120];
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            byte_index <= 0;
            row1_shift <= 0;
            row2_shift <= 0;
            frame_done <= 0;
        end else begin
            frame_done <= 0;
            case (state)
                IDLE: if (frame_valid && frame_ready) begin
                    row1_shift <= line1;
                    row2_shift <= line2;
                    byte_index <= 0;
                    state <= SEND;
                end
                SEND: if (tx_ready) state <= WAIT_DONE;
                WAIT_DONE: if (tx_done) begin
                    if (byte_index >= 6'd1 && byte_index <= 6'd16)
                        row1_shift <= {row1_shift[119:0],8'h20};
                    else if (byte_index >= 6'd18 && byte_index <= 6'd33)
                        row2_shift <= {row2_shift[119:0],8'h20};
                    if (byte_index == 6'd33) begin
                        frame_done <= 1'b1;
                        state <= IDLE;
                    end else begin
                        byte_index <= byte_index + 1'b1;
                        state <= SEND;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
