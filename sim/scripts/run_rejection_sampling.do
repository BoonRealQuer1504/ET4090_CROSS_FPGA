# P3.5 - Rejection sampler simulation.
# Run from the repository root in ModelSim.

if {![file isdirectory work]} {
    vlib work
}

vmap work work

vlog rtl/sampling/cross_rejection_sampler.v
vlog tb/sampling/tb_cross_rejection_sampler.v

vsim -voptargs=+acc work.tb_cross_rejection_sampler

view wave

add wave -divider {Control}
add wave sim:/tb_cross_rejection_sampler/clk
add wave sim:/tb_cross_rejection_sampler/rst_n
add wave sim:/tb_cross_rejection_sampler/start
add wave -radix unsigned sim:/tb_cross_rejection_sampler/field_sel
add wave sim:/tb_cross_rejection_sampler/busy
add wave sim:/tb_cross_rejection_sampler/done
add wave sim:/tb_cross_rejection_sampler/error

add wave -divider {Input}
add wave -radix hexadecimal sim:/tb_cross_rejection_sampler/in_data
add wave sim:/tb_cross_rejection_sampler/in_valid
add wave sim:/tb_cross_rejection_sampler/in_ready

add wave -divider {Sampler}
add wave -radix unsigned sim:/tb_cross_rejection_sampler/dut/state
add wave -radix hexadecimal sim:/tb_cross_rejection_sampler/dut/bit_buffer
add wave -radix unsigned sim:/tb_cross_rejection_sampler/dut/buffered_bits
add wave -radix unsigned sim:/tb_cross_rejection_sampler/dut/candidate
add wave -radix unsigned sim:/tb_cross_rejection_sampler/rejected_count

add wave -divider {Output}
add wave -radix unsigned sim:/tb_cross_rejection_sampler/sample_data
add wave sim:/tb_cross_rejection_sampler/sample_valid
add wave sim:/tb_cross_rejection_sampler/sample_ready

transcript file results/simulation/rejection_sampling.log

run -all
wave zoom full
