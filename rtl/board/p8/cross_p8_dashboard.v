// P8A.5.1: display-only integration. All telemetry is in clk domain.
// No output is fed back to the CROSS controller.
module cross_p8_dashboard #(
    parameter integer HEARTBEAT_HALF_CYCLES = 25000000,
    parameter integer OP_HOLD_CYCLES = 12500000,
    parameter integer POWER_WAIT_CYCLES = 2500000,
    parameter integer FIRST_WAIT_CYCLES = 250000,
    parameter integer SECOND_WAIT_CYCLES = 10000,
    parameter integer NORMAL_WAIT_CYCLES = 5000,
    parameter integer LONG_WAIT_CYCLES = 150000,
    parameter integer SETUP_CYCLES = 50,
    parameter integer ENABLE_CYCLES = 50,
    parameter integer HOLD_CYCLES = 50
)(
    input wire clk, rst_n,
    input wire start,
    input wire [1:0] opcode,
    input wire [4:0] profile,
    input wire active, finished, failed, accepted,
    input wire [31:0] cycles,
    output wire [8:0] ledg,
    output wire [55:0] hex_n,
    output wire [7:0] lcd_data,
    output wire lcd_rs, lcd_en, lcd_rw, lcd_on
);
    wire display_valid, display_overflow;
    wire [127:0] line1, line2;
    wire frame_valid, frame_ready, frame_busy, frame_done;
    wire tx_valid, tx_ready, tx_done, tx_rs, init_done;
    wire [7:0] tx_data;

    cross_p8_led_status #(
        .HEARTBEAT_HALF_CYCLES(HEARTBEAT_HALF_CYCLES),
        .OP_HOLD_CYCLES(OP_HOLD_CYCLES)
    ) leds (
        .clk(clk), .rst_n(rst_n), .start(start), .opcode(opcode),
        .active(active), .finished(finished), .failed(failed),
        .accepted(accepted), .ledg(ledg)
    );
    cross_p8_hex_display hex_display (
        .clk(clk), .rst_n(rst_n), .start(start), .finished(finished),
        .cycles(cycles), .hex_n(hex_n), .display_valid(display_valid),
        .display_overflow(display_overflow)
    );
    cross_p8_lcd_status formatter (
        .clk(clk), .rst_n(rst_n), .start(start), .opcode(opcode),
        .profile(profile), .finished(finished), .failed(failed),
        .accepted(accepted), .frame_ready(frame_ready),
        .frame_valid(frame_valid), .line1(line1), .line2(line2)
    );
    cross_p8_lcd_text renderer (
        .clk(clk), .rst_n(rst_n), .init_done(init_done),
        .frame_valid(frame_valid), .line1(line1), .line2(line2),
        .frame_ready(frame_ready), .frame_busy(frame_busy), .frame_done(frame_done),
        .tx_valid(tx_valid), .tx_rs(tx_rs), .tx_data(tx_data),
        .tx_ready(tx_ready), .tx_done(tx_done)
    );
    cross_p8_lcd_writer #(
        .POWER_WAIT_CYCLES(POWER_WAIT_CYCLES), .FIRST_WAIT_CYCLES(FIRST_WAIT_CYCLES),
        .SECOND_WAIT_CYCLES(SECOND_WAIT_CYCLES), .NORMAL_WAIT_CYCLES(NORMAL_WAIT_CYCLES),
        .LONG_WAIT_CYCLES(LONG_WAIT_CYCLES), .SETUP_CYCLES(SETUP_CYCLES),
        .ENABLE_CYCLES(ENABLE_CYCLES), .HOLD_CYCLES(HOLD_CYCLES)
    ) writer (
        .clk(clk), .rst_n(rst_n), .tx_valid(tx_valid), .tx_rs(tx_rs),
        .tx_data(tx_data), .tx_ready(tx_ready), .tx_done(tx_done),
        .init_done(init_done), .lcd_data(lcd_data), .lcd_rs(lcd_rs),
        .lcd_en(lcd_en), .lcd_rw(lcd_rw), .lcd_on(lcd_on)
    );
endmodule
