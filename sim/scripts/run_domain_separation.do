onerror {abort}

catch {quit -sim}

file mkdir results/simulation

if {![file exists work]} {
    vlib work
}

vmap work work

transcript file results/simulation/domain_separation_simulation.log

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog rtl/keccak/cross_shake_dsc.v
vlog tb/keccak/tb_cross_shake_dsc.v

vsim -onfinish stop -voptargs="+acc" work.tb_cross_shake_dsc

view wave

add wave sim:/tb_cross_shake_dsc/clk
add wave sim:/tb_cross_shake_dsc/rst_n
add wave sim:/tb_cross_shake_dsc/start
add wave sim:/tb_cross_shake_dsc/busy
add wave sim:/tb_cross_shake_dsc/done
add wave sim:/tb_cross_shake_dsc/error

add wave -radix unsigned sim:/tb_cross_shake_dsc/msg_len
add wave -radix hexadecimal sim:/tb_cross_shake_dsc/dsc

add wave -radix unsigned sim:/tb_cross_shake_dsc/dut/state
add wave -radix unsigned sim:/tb_cross_shake_dsc/dut/remaining
add wave -radix hexadecimal sim:/tb_cross_shake_dsc/dut/dsc_reg

add wave -radix hexadecimal sim:/tb_cross_shake_dsc/in_data
add wave sim:/tb_cross_shake_dsc/in_valid
add wave sim:/tb_cross_shake_dsc/in_ready

add wave -radix hexadecimal sim:/tb_cross_shake_dsc/dut/shake_in_data
add wave sim:/tb_cross_shake_dsc/dut/shake_in_valid
add wave sim:/tb_cross_shake_dsc/dut/shake_in_ready

add wave -radix hexadecimal sim:/tb_cross_shake_dsc/out_data
add wave sim:/tb_cross_shake_dsc/out_valid
add wave sim:/tb_cross_shake_dsc/out_ready

run -all
wave zoom full
