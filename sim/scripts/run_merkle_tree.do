onerror {abort}

if {![file exists merkle_work]} {
    vlib merkle_work
}

vmap merkle_work merkle_work

file mkdir results/simulation

transcript file results/simulation/merkle_tree_simulation.log

vlog -work merkle_work rtl/keccak/cross_keccak_round.v
vlog -work merkle_work rtl/keccak/cross_keccak_f1600.v
vlog -work merkle_work rtl/keccak/cross_shake.v
vlog -work merkle_work rtl/keccak/cross_shake_dsc.v

vlog -work merkle_work rtl/memory/cross_sdp_ram.v
vlog -work merkle_work rtl/memory/cross_tree_memory.v

vlog -work merkle_work rtl/tree/cross_merkle_layout.v
vlog -work merkle_work rtl/tree/cross_merkle_tree_ctrl.v

vlog -work merkle_work tb/tree/tb_cross_merkle_tree_ctrl.v

vsim -onfinish stop -voptargs="+acc" merkle_work.tb_cross_merkle_tree_ctrl

view wave

set b /tb_cross_merkle_tree_ctrl

add wave -divider CONTROL
add wave $b/clk
add wave $b/rst_n
add wave $b/start
add wave $b/busy
add wave $b/done
add wave $b/error
add wave -radix unsigned $b/dut/state

add wave -divider TREE_ADDRESS
add wave -radix unsigned $b/profile
add wave -radix unsigned $b/dut/job_step
add wave -radix unsigned $b/dut/parent_node
add wave -radix unsigned $b/dut/child_first
add wave -radix unsigned $b/dut/child_node
add wave -radix unsigned $b/dut/child_word
add wave -radix unsigned $b/dut/bytes_left

add wave -divider SHAKE
add wave $b/shake_start
add wave $b/shake_busy
add wave $b/shake_done
add wave -radix hexadecimal $b/shake_dsc
add wave -radix unsigned $b/shake_msg_len
add wave -radix unsigned $b/shake_out_len
add wave -radix hexadecimal $b/shake_in_data
add wave $b/shake_in_valid
add wave $b/shake_in_ready
add wave -radix hexadecimal $b/shake_out_data
add wave $b/shake_out_valid
add wave $b/shake_out_ready

add wave -divider HASH_MEMORY
add wave $b/mem_rd_valid
add wave $b/mem_rd_ready
add wave -radix unsigned $b/mem_rd_node
add wave $b/mem_wr_valid
add wave $b/mem_wr_ready
add wave -radix unsigned $b/mem_wr_node
add wave -radix unsigned $b/mem_wr_word
add wave -radix hexadecimal $b/mem_wr_data

add wave -divider ROOT_OUTPUT
add wave $b/out_valid
add wave $b/out_ready
add wave -radix unsigned $b/out_word
add wave -radix hexadecimal $b/out_data

configure wave -namecolwidth 380
configure wave -valuecolwidth 100
configure wave -timelineunits ns

run -all
