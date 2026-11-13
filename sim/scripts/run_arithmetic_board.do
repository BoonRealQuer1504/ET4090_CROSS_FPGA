# From ModelSim Transcript, first: cd C:/FPGA/cross-fpga-de2-115
# Run using: do sim/scripts/run_arithmetic_board.do
if {![file exists work]} {vlib work}
vmap work work
vlog rtl/arithmetic/cross_mod7.v
vlog rtl/arithmetic/cross_mod127.v
vlog rtl/arithmetic/cross_mod509.v
vlog rtl/arithmetic/cross_arithmetic_unit.v
vlog rtl/board/cross_arithmetic_board_top.v
vlog tb/board/tb_cross_arithmetic_board_top.v
vsim work.tb_cross_arithmetic_board_top
add wave -r sim:/tb_cross_arithmetic_board_top/*
add wave -r sim:/tb_cross_arithmetic_board_top/dut/*
add wave -r sim:/tb_cross_arithmetic_board_top/dut/u_alu/*
run 1000 ns
wave zoom full
run -all
wave zoom full
