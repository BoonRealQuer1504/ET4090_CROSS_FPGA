module cross_shake_dsc #(parameter MSG_W=16, parameter INPUT_PIPELINE=0) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,

    input  wire        mode_shake256,
    input  wire [MSG_W-1:0] msg_len,
    input  wire [15:0] out_len,
    input  wire [15:0] dsc,

    input  wire [7:0]  in_data,
    input  wire        in_valid,
    output wire        in_ready,

    output wire [7:0]  out_data,
    output wire        out_valid,
    input  wire        out_ready,

    output wire        busy,
    output reg         done,
    output reg         error
);

    localparam IDLE      = 3'd0;
    localparam MESSAGE   = 3'd1;
    localparam DSC_LOW   = 3'd2;
    localparam DSC_HIGH  = 3'd3;
    localparam WAIT_DONE = 3'd4;

    reg [2:0]  state;
    reg [MSG_W-1:0] remaining;
    reg [15:0] dsc_reg;

    wire        shake_start;
    wire [MSG_W-1:0] shake_msg_len;
    wire [7:0]  shake_in_data;
    wire        shake_in_valid;
    wire        shake_in_ready;
    wire [7:0]  core_in_data;
    wire        core_in_valid;
    wire        core_in_ready;
    wire        shake_out_valid;
    wire        shake_busy;
    wire        shake_done;

    wire bad_length = (msg_len > ({MSG_W{1'b1}} - 2));

    assign busy = (state != IDLE);

    assign shake_start = start && !busy && !bad_length;

    assign shake_msg_len = msg_len + 16'd2;

    // Input multiplexer
    assign shake_in_data =
        (state == MESSAGE)  ? in_data :
        (state == DSC_LOW)  ? dsc_reg[7:0] :
        (state == DSC_HIGH) ? dsc_reg[15:8] :
                              8'd0;

    assign shake_in_valid =
        (state == MESSAGE)  ? in_valid :
        (state == DSC_LOW)  ? 1'b1 :
        (state == DSC_HIGH) ? 1'b1 :
                              1'b0;

    assign in_ready =
        (state == MESSAGE) && shake_in_ready;

    assign out_valid = busy && shake_out_valid;

    // Optional one-entry elastic input register. The DSC FSM advances on
    // acceptance into this register; the core advances on its own handshake.
    // The byte and valid bit stay unchanged while the downstream is stalled.
    // A consumed byte can be replaced on the same rising edge (1 byte/clock).
    generate
        if (INPUT_PIPELINE != 0) begin : g_input_pipeline
            reg [7:0] pipe_data;
            reg       pipe_valid;

            assign shake_in_ready = !pipe_valid || core_in_ready;
            assign core_in_data = pipe_data;
            assign core_in_valid = pipe_valid;

            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    pipe_data  <= 8'd0;
                    pipe_valid <= 1'b0;
                end else if (shake_in_ready) begin
                    pipe_valid <= shake_in_valid;
                    if (shake_in_valid)
                        pipe_data <= shake_in_data;
                end
            end
        end else begin : g_input_bypass
            assign shake_in_ready = core_in_ready;
            assign core_in_data = shake_in_data;
            assign core_in_valid = shake_in_valid;
        end
    endgenerate

    cross_shake #(.MSG_W(MSG_W)) u_shake (
        .clk(clk),
        .rst_n(rst_n),
        .start(shake_start),
        .mode_shake256(mode_shake256),
        .msg_len(shake_msg_len),
        .out_len(out_len),

        .in_data(core_in_data),
        .in_valid(core_in_valid),
        .in_ready(core_in_ready),

        .out_data(out_data),
        .out_valid(shake_out_valid),
        .out_ready(busy && out_ready),

        .busy(shake_busy),
        .done(shake_done)
    );

    // Domain separation controller
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            remaining <= 16'd0;
            dsc_reg   <= 16'd0;
            done      <= 1'b0;
            error     <= 1'b0;
        end else begin
            done  <= 1'b0;
            error <= 1'b0;

            case (state)

                IDLE: begin
                    if (start) begin
                        if (bad_length) begin
                            done  <= 1'b1;
                            error <= 1'b1;
                        end else begin
                            dsc_reg   <= dsc;
                            remaining <= msg_len;

                            if (msg_len == 16'd0)
                                state <= DSC_LOW;
                            else
                                state <= MESSAGE;
                        end
                    end
                end

                MESSAGE: begin
                    if (shake_in_valid &&
                        shake_in_ready) begin

                        remaining <= remaining - 16'd1;

                        if (remaining == 16'd1)
                            state <= DSC_LOW;
                    end
                end

                DSC_LOW: begin
                    if (shake_in_valid &&
                        shake_in_ready)
                        state <= DSC_HIGH;
                end

                DSC_HIGH: begin
                    if (shake_in_valid &&
                        shake_in_ready)
                        state <= WAIT_DONE;
                end

                WAIT_DONE: begin
                    if (shake_done) begin
                        state <= IDLE;
                        done  <= 1'b1;
                    end
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
