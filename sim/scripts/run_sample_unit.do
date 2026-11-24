catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/sample_unit_simulation.log

if {![file isdirectory work]} {
    vlib work
}

vmap work work

vlog rtl/keccak/cross_keccak_round.v
vlog rtl/keccak/cross_keccak_f1600.v
vlog rtl/keccak/cross_shake.v
vlog rtl/common/cross_fifo.v
vlog rtl/sampling/cross_rejection_sampler.v
vlog rtl/sampling/cross_sample_unit.v
vlog tb/sampling/tb_cross_sample_unit.v

vsim -onfinish stop -voptargs="+acc" work.tb_cross_sample_unit

add wave -divider {Control}
add wave sim:/tb_cross_sample_unit/clk
add wave sim:/tb_cross_sample_unit/rst_n
add wave sim:/tb_cross_sample_unit/start
add wave sim:/tb_cross_sample_unit/busy
add wave sim:/tb_cross_sample_unit/done
add wave sim:/tb_cross_sample_unit/error
add wave -radix unsigned sim:/tb_cross_sample_unit/dut/state

add wave -divider {SHAKE}
add wave -radix hexadecimal sim:/tb_cross_sample_unit/dut/shake_out_data
add wave sim:/tb_cross_sample_unit/dut/shake_out_valid
add wave sim:/tb_cross_sample_unit/dut/shake_out_ready
add wave sim:/tb_cross_sample_unit/dut/shake_done

add wave -divider {FIFO}
add wave -radix unsigned sim:/tb_cross_sample_unit/dut/fifo_level
add wave -radix unsigned sim:/tb_cross_sample_unit/dut/u_fifo/wr_ptr
add wave -radix unsigned sim:/tb_cross_sample_unit/dut/u_fifo/rd_ptr
add wave -radix hexadecimal sim:/tb_cross_sample_unit/dut/fifo_data
add wave sim:/tb_cross_sample_unit/dut/fifo_wr_ready
add wave sim:/tb_cross_sample_unit/dut/fifo_rd_valid

add wave -divider {Sampler}
add wave sim:/tb_cross_sample_unit/dut/sampler_in_ready
add wave sim:/tb_cross_sample_unit/dut/sampler_done
add wave -radix unsigned sim:/tb_cross_sample_unit/rejected_count

add wave -divider {Output}
add wave -radix unsigned sim:/tb_cross_sample_unit/sample_data
add wave sim:/tb_cross_sample_unit/sample_valid
add wave sim:/tb_cross_sample_unit/sample_ready

run -all
wave zoom full
