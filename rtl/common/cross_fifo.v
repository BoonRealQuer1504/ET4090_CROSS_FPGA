module cross_fifo (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       clear,

    input  wire [7:0] wr_data,
    input  wire       wr_valid,
    output wire       wr_ready,

    output wire [7:0] rd_data,
    output wire       rd_valid,
    input  wire       rd_ready,

    output reg  [4:0] count
);

    reg [7:0] mem [0:15];

    reg [3:0] wr_ptr;
    reg [3:0] rd_ptr;

    wire push;
    wire pop;

    assign wr_ready = (count < 5'd16);
    assign rd_valid = (count != 5'd0);

    assign rd_data = rd_valid ? mem[rd_ptr] : 8'd0;

    assign push = wr_valid && wr_ready;
    assign pop  = rd_valid && rd_ready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 4'd0;
            rd_ptr <= 4'd0;
            count  <= 5'd0;
        end else if (clear) begin
            wr_ptr <= 4'd0;
            rd_ptr <= 4'd0;
            count  <= 5'd0;
        end else begin

            if (push) begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= wr_ptr + 4'd1;
            end

            if (pop) begin
                rd_ptr <= rd_ptr + 4'd1;
            end

            case ({push, pop})
                2'b10: count <= count + 5'd1;
                2'b01: count <= count - 5'd1;
                default: count <= count;
            endcase
        end
    end

endmodule
