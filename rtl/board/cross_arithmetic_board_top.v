// P2.HW: DE2-115 arithmetic ALU hardware demonstration
// SW[8:0]  : data, SW[10:9] : field, SW[12:11] : operation
// KEY[0]   : latch A, KEY[1] : latch B, KEY[3] : reset (active-low)
// KEY[2] is reserved. Push-buttons are active-low and debounced on board.
module cross_arithmetic_board_top (
    input  wire        CLOCK_50,
    input  wire [17:0] SW,
    input  wire [3:0]  KEY,
    output wire [17:0] LEDR,
    output wire [8:0]  LEDG,
    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1,
    output wire [6:0]  HEX2
);
    // Synchronize asynchronous push-button inputs to the FPGA clock.
    reg [1:0] key0_sync;
    reg [1:0] key1_sync;
    reg       key0_prev;
    reg       key1_prev;
    reg [8:0] a_reg;
    reg [8:0] b_reg;
    reg       a_loaded;
    reg       b_loaded;

    wire load_a = key0_prev && !key0_sync[1]; // 1 -> 0 means pressed
    wire load_b = key1_prev && !key1_sync[1];

    always @(posedge CLOCK_50 or negedge KEY[3]) begin
        if (!KEY[3]) begin
            key0_sync <= 2'b11;
            key1_sync <= 2'b11;
            key0_prev <= 1'b1;
            key1_prev <= 1'b1;
            a_reg     <= 9'd0;
            b_reg     <= 9'd0;
            a_loaded  <= 1'b0;
            b_loaded  <= 1'b0;
        end else begin
            key0_sync <= {key0_sync[0], KEY[0]};
            key1_sync <= {key1_sync[0], KEY[1]};
            key0_prev <= key0_sync[1];
            key1_prev <= key1_sync[1];
            if (load_a) begin
                a_reg    <= SW[8:0];
                a_loaded <= 1'b1;
            end
            if (load_b) begin
                b_reg    <= SW[8:0];
                b_loaded <= 1'b1;
            end
        end
    end

    wire [8:0] alu_result;
    wire       alu_valid;
    cross_arithmetic_unit u_alu (
        .field_sel(SW[10:9]),
        .opcode(SW[12:11]),
        .a(a_reg),
        .b(b_reg),
        .result(alu_result),
        .valid(alu_valid)
    );

    // Do not show a valid result until both operands have been loaded.
    wire active_valid = a_loaded && b_loaded && alu_valid;
    wire [8:0] show_result = active_valid ? alu_result : 9'd0;

    assign LEDR = {8'b0, active_valid, show_result}; // LEDR[9]=valid
    assign LEDG = {6'b0, b_loaded, a_loaded, active_valid};

    // HEX displays are common-anode, active-low, hexadecimal (not decimal).
    assign HEX0 = hex_to_7seg(show_result[3:0]);
    assign HEX1 = hex_to_7seg(show_result[7:4]);
    assign HEX2 = hex_to_7seg({3'b000, show_result[8]});

    // Segment order [6:0] = {g,f,e,d,c,b,a}; 0 means ON.
    function [6:0] hex_to_7seg;
        input [3:0] digit;
        begin
            case (digit)
                4'h0: hex_to_7seg = 7'b1000000;
                4'h1: hex_to_7seg = 7'b1111001;
                4'h2: hex_to_7seg = 7'b0100100;
                4'h3: hex_to_7seg = 7'b0110000;
                4'h4: hex_to_7seg = 7'b0011001;
                4'h5: hex_to_7seg = 7'b0010010;
                4'h6: hex_to_7seg = 7'b0000010;
                4'h7: hex_to_7seg = 7'b1111000;
                4'h8: hex_to_7seg = 7'b0000000;
                4'h9: hex_to_7seg = 7'b0010000;
                4'hA: hex_to_7seg = 7'b0001000;
                4'hB: hex_to_7seg = 7'b0000011;
                4'hC: hex_to_7seg = 7'b1000110;
                4'hD: hex_to_7seg = 7'b0100001;
                4'hE: hex_to_7seg = 7'b0000110;
                4'hF: hex_to_7seg = 7'b0001110;
            endcase
        end
    endfunction
endmodule
