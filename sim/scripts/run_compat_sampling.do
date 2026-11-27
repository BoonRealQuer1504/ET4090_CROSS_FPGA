catch {quit -sim}

transcript file results/simulation/fixed_budget_sampling.log

if {![file exists work]} {
    vlib work
}

vmap work work

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog rtl/keccak/cross_shake_dsc.v

vlog rtl/sampling/cross_fixed_sampler.v
vlog rtl/sampling/cross_sample_unit_v22.v

vlog tb/sampling/tb_cross_sample_unit_v22.v

vsim -onfinish stop -voptargs="+acc" work.tb_cross_sample_unit_v22

set TB sim:/tb_cross_sample_unit_v22

add wave -divider CONTROL
add wave $TB/clk
add wave $TB/rst_n
add wave $TB/start
add wave $TB/busy
add wave $TB/done
add wave $TB/error
add wave -radix unsigned $TB/dut/state

add wave -divider CONFIGURATION
add wave -radix hexadecimal $TB/dsc
add wave -radix unsigned $TB/count0
add wave -radix unsigned $TB/budget0
add wave -radix unsigned $TB/count1
add wave -radix unsigned $TB/budget1

add wave -divider SAMPLER
add wave -radix unsigned $TB/dut/u_sampler/bit_count
add wave -radix hexadecimal $TB/dut/u_sampler/bit_buf
add wave -radix unsigned $TB/dut/u_sampler/candidate
add wave -radix unsigned $TB/dut/u_sampler/accept_limit
add wave -radix unsigned $TB/dut/u_sampler/samples_left
add wave -radix unsigned $TB/dut/u_sampler/bytes_left
add wave $TB/dut/u_sampler/nonzero_reg

add wave -divider OUTPUT
add wave $TB/sample_segment
add wave -radix unsigned $TB/sample_data
add wave $TB/sample_valid
add wave $TB/sample_ready
add wave -radix hexadecimal $TB/tail_data
add wave $TB/tail_valid
add wave $TB/tail_ready

run -all
wave zoom full
