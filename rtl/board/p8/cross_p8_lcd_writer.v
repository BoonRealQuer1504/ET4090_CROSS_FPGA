// P8A.4.1: write-only HD44780 byte transport and initialization.
// All delay parameters are positive clock counts. Defaults: 50 MHz.
module cross_p8_lcd_writer #(
    parameter integer POWER_WAIT_CYCLES = 2500000, // 50 ms
    parameter integer FIRST_WAIT_CYCLES = 250000,  // 5 ms
    parameter integer SECOND_WAIT_CYCLES = 10000,  // 200 us
    parameter integer NORMAL_WAIT_CYCLES = 5000,   // 100 us
    parameter integer LONG_WAIT_CYCLES = 150000,   // 3 ms
    parameter integer SETUP_CYCLES = 50,            // 1 us
    parameter integer ENABLE_CYCLES = 50,           // 1 us
    parameter integer HOLD_CYCLES = 50              // 1 us
)(
    input wire clk, rst_n,
    input wire tx_valid, tx_rs,
    input wire [7:0] tx_data,
    output wire tx_ready,
    output reg tx_done, init_done,
    output reg [7:0] lcd_data,
    output reg lcd_rs, lcd_en,
    output wire lcd_rw, lcd_on
);
    localparam [2:0] POWER=0, SETUP=1, PULSE=2, HOLD=3,
                     WAIT_EXEC=4, IDLE=5;
    reg [2:0] state;
    reg [2:0] init_index;
    reg [31:0] timer, exec_cycles;

    assign lcd_rw = 1'b0;
    // Keep the LCD powered during FPGA reset; reinitialize after reset.
    assign lcd_on = 1'b1;
    assign tx_ready = rst_n && init_done && (state == IDLE);

    function [7:0] init_byte;
        input [2:0] idx;
        begin
            case (idx)
                0,1,2: init_byte = 8'h30;
                3: init_byte = 8'h38; // 8-bit, 2 lines, 5x8
                4: init_byte = 8'h08; // display off
                5: init_byte = 8'h01; // clear display
                6: init_byte = 8'h06; // increment, no display shift
                7: init_byte = 8'h0c; // display on, cursor off
                default: init_byte = 8'h30;
            endcase
        end
    endfunction

    function [31:0] init_wait;
        input [2:0] idx;
        begin
            case (idx)
                0: init_wait = FIRST_WAIT_CYCLES;
                1: init_wait = SECOND_WAIT_CYCLES;
                5: init_wait = LONG_WAIT_CYCLES;
                default: init_wait = NORMAL_WAIT_CYCLES;
            endcase
        end
    endfunction

    // RS and data are latched before EN rises, and remain stable through HOLD.
    task launch_byte;
        input rs;
        input [7:0] data;
        input [31:0] wait_cycles;
        begin
            lcd_rs <= rs;
            lcd_data <= data;
            exec_cycles <= wait_cycles;
            timer <= SETUP_CYCLES - 1;
            state <= SETUP;
        end
    endtask

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= POWER;
            timer <= POWER_WAIT_CYCLES - 1;
            exec_cycles <= 0;
            init_index <= 0;
            init_done <= 0;
            tx_done <= 0;
            lcd_en <= 0;
            lcd_rs <= 0;
            lcd_data <= 0;
        end else begin
            tx_done <= 0;
            case (state)
                POWER: if (timer != 0) timer <= timer - 1'b1;
                       else launch_byte(1'b0, init_byte(0), init_wait(0));
                SETUP: if (timer != 0) timer <= timer - 1'b1;
                       else begin
                           lcd_en <= 1;
                           timer <= ENABLE_CYCLES - 1;
                           state <= PULSE;
                       end
                PULSE: if (timer != 0) timer <= timer - 1'b1;
                       else begin
                           lcd_en <= 0;
                           timer <= HOLD_CYCLES - 1;
                           state <= HOLD;
                       end
                HOLD: if (timer != 0) timer <= timer - 1'b1;
                      else begin
                          timer <= exec_cycles - 1'b1;
                          state <= WAIT_EXEC;
                      end
                WAIT_EXEC: if (timer != 0) timer <= timer - 1'b1;
                           else if (!init_done) begin
                               if (init_index == 7) begin
                                   init_done <= 1;
                                   state <= IDLE;
                               end else begin
                                   init_index <= init_index + 1'b1;
                                   launch_byte(1'b0, init_byte(init_index + 1'b1),
                                               init_wait(init_index + 1'b1));
                               end
                           end else begin
                               tx_done <= 1;
                               state <= IDLE;
                           end
                IDLE: if (tx_valid) begin
                    // Return-home command uses DB0 as don't-care (02 or 03).
                    launch_byte(tx_rs, tx_data,
                        (!tx_rs && (tx_data == 8'h01 || tx_data[7:1] == 7'b0000001))
                        ? LONG_WAIT_CYCLES : NORMAL_WAIT_CYCLES);
                end
                default: begin
                    state <= POWER;
                    timer <= POWER_WAIT_CYCLES - 1;
                    init_done <= 0;
                    init_index <= 0;
                    lcd_en <= 0;
                end
            endcase
        end
    end
endmodule
