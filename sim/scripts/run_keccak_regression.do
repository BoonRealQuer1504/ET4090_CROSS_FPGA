# P3.3 - Keccak-f[1600] Regression
# Run inside ModelSim, from the repository root.

if {![file isdirectory work]} {
    vlib work
}

vmap work work

# Compile RTL and testbench
vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog tb/keccak/tb_cross_keccak_regression.v

# Start simulation
vsim -voptargs=+acc work.tb_cross_keccak_regression

# Configure waveform
view wave

add wave -divider {Clock_and_Control}
add wave sim:/tb_cross_keccak_regression/clk
add wave sim:/tb_cross_keccak_regression/rst_n
add wave sim:/tb_cross_keccak_regression/start
add wave sim:/tb_cross_keccak_regression/busy
add wave sim:/tb_cross_keccak_regression/done

add wave -radix unsigned sim:/tb_cross_keccak_regression/round_idx

add wave -divider {Internal_State}
add wave -radix hexadecimal sim:/tb_cross_keccak_regression/dut/state_reg
add wave -radix hexadecimal sim:/tb_cross_keccak_regression/dut/next_state

add wave -divider {Inputs_and_Outputs}
add wave -radix hexadecimal sim:/tb_cross_keccak_regression/state_in
add wave -radix hexadecimal sim:/tb_cross_keccak_regression/state_out

# Save simulation transcript
transcript file results/simulation/keccak_f1600_regression.log

# Execute regression
run -all
wave zoom full
