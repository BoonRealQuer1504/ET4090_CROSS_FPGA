# P3.4 - SHAKE128 / SHAKE256 ModelSim regression.
# Run from the CROSS FPGA repository root.

if {![file isdirectory work]} {
    vlib work
}

vmap work work

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog tb/keccak/tb_cross_shake.v

vsim -voptargs=+acc work.tb_cross_shake

view wave

add wave -divider {Control}
add wave sim:/tb_cross_shake/clk
add wave sim:/tb_cross_shake/rst_n
add wave sim:/tb_cross_shake/start
add wave sim:/tb_cross_shake/mode_shake256
add wave sim:/tb_cross_shake/busy
add wave sim:/tb_cross_shake/done

add wave -divider {Input_Handshake}
add wave -radix unsigned sim:/tb_cross_shake/msg_len
add wave -radix hexadecimal sim:/tb_cross_shake/in_data
add wave sim:/tb_cross_shake/in_valid
add wave sim:/tb_cross_shake/in_ready

add wave -divider {Output_Handshake}
add wave -radix unsigned sim:/tb_cross_shake/out_len
add wave -radix hexadecimal sim:/tb_cross_shake/out_data
add wave sim:/tb_cross_shake/out_valid
add wave sim:/tb_cross_shake/out_ready

add wave -divider {SHAKE_Internal_Control}
add wave -radix unsigned sim:/tb_cross_shake/dut/phase
add wave -radix unsigned sim:/tb_cross_shake/dut/absorb_pos
add wave -radix unsigned sim:/tb_cross_shake/dut/squeeze_pos
add wave -radix unsigned sim:/tb_cross_shake/dut/msg_remaining
add wave -radix unsigned sim:/tb_cross_shake/dut/out_remaining
add wave -radix unsigned sim:/tb_cross_shake/dut/u_keccak/round_idx

transcript file results/simulation/shake_simulation.log

run -all
wave zoom full
