catch {quit -sim}

file mkdir results/simulation

if {![file isdirectory work]} {
    vlib work
}

vmap work work

transcript file results/simulation/sample_unit_board_simulation.log

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog rtl/common/cross_fifo.v
vlog rtl/sampling/cross_rejection_sampler.v
vlog rtl/sampling/cross_sample_unit.v

vlog rtl/board/cross_sample_test_rom.v
vlog rtl/board/cross_sample_unit_board_top.v
vlog tb/board/tb_cross_sample_unit_board_top.v

vsim -onfinish stop -voptargs=+acc work.tb_cross_sample_unit_board_top

view wave

add wave -divider {Board_Control}
add wave sim:/tb_cross_sample_unit_board_top/CLOCK_50
add wave -radix binary sim:/tb_cross_sample_unit_board_top/KEY
add wave sim:/tb_cross_sample_unit_board_top/dut/rst_n
add wave sim:/tb_cross_sample_unit_board_top/dut/start_pressed

add wave -divider {Self_Test_FSM}
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/state
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/test_id
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/byte_count
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/sample_count
add wave -radix binary sim:/tb_cross_sample_unit_board_top/dut/pass_map
add wave sim:/tb_cross_sample_unit_board_top/dut/case_bad

add wave -divider {Sample_Comparison}
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/sample_data
add wave -radix unsigned sim:/tb_cross_sample_unit_board_top/dut/expected_sample
add wave sim:/tb_cross_sample_unit_board_top/dut/sample_valid
add wave sim:/tb_cross_sample_unit_board_top/dut/sample_ready
add wave sim:/tb_cross_sample_unit_board_top/dut/core_done
add wave sim:/tb_cross_sample_unit_board_top/dut/core_error

add wave -divider {Board_Output}
add wave sim:/tb_cross_sample_unit_board_top/dut/passed
add wave sim:/tb_cross_sample_unit_board_top/dut/failed
add wave -radix binary sim:/tb_cross_sample_unit_board_top/LEDG
add wave -radix binary sim:/tb_cross_sample_unit_board_top/LEDR

run -all
wave zoom full
