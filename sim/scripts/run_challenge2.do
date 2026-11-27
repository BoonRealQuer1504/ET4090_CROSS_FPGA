catch {quit -sim}

transcript file results/simulation/challenge2_simulation.log

if {![file exists work]} {
    vlib work
}

vmap work work

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog rtl/keccak/cross_shake_dsc.v

vlog rtl/sampling/cross_fixed_weight_sampler.v
vlog rtl/sampling/cross_challenge2_unit.v

vlog tb/sampling/tb_cross_challenge2_unit.v

vsim -onfinish stop -voptargs="+acc" work.tb_cross_challenge2_unit

set TB sim:/tb_cross_challenge2_unit

add wave -divider CONTROL
add wave $TB/clk
add wave $TB/rst_n
add wave $TB/start
add wave $TB/busy
add wave $TB/done
add wave $TB/error

add wave -divider CONFIGURATION
add wave -radix unsigned $TB/length_t
add wave -radix unsigned $TB/weight_w
add wave -radix unsigned $TB/byte_budget
add wave -radix hexadecimal $TB/dut/dsc

add wave -divider FISHER_YATES
add wave -radix unsigned $TB/dut/u_sampler/state
add wave -radix unsigned $TB/dut/u_sampler/curr
add wave -radix unsigned $TB/dut/u_sampler/dest
add wave -radix unsigned $TB/dut/u_sampler/limit
add wave -radix unsigned $TB/dut/u_sampler/width
add wave -radix unsigned $TB/dut/u_sampler/candidate
add wave $TB/dut/u_sampler/reject_candidate
add wave -radix unsigned $TB/dut/u_sampler/bit_count
add wave -radix unsigned $TB/dut/u_sampler/bytes_left

add wave -divider RAM
add wave -radix unsigned $TB/dut/u_sampler/ram_addr
add wave $TB/dut/u_sampler/ram_we
add wave $TB/dut/u_sampler/ram_re
add wave $TB/dut/u_sampler/ram_d
add wave $TB/dut/u_sampler/ram_q
add wave $TB/dut/u_sampler/curr_value

add wave -divider OUTPUT
add wave -radix unsigned $TB/out_index
add wave $TB/out_bit
add wave $TB/out_valid
add wave $TB/out_ready

run -all
wave zoom full
