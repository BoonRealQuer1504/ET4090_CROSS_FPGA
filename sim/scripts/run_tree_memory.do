file mkdir results/simulation

transcript file results/simulation/tree_memory_simulation.log

if {![file exists work_memory]} {
    vlib work_memory
}

vmap memory_work work_memory

vlog -work memory_work rtl/memory/cross_sdp_ram.v
vlog -work memory_work rtl/memory/cross_tree_memory.v
vlog -work memory_work tb/memory/tb_cross_tree_memory.v

vsim -onfinish stop -voptargs="+acc" memory_work.tb_cross_tree_memory

add wave -divider CONTROL
add wave sim:/tb_cross_tree_memory/clk
add wave sim:/tb_cross_tree_memory/rst_n

add wave -divider WRITE
add wave sim:/tb_cross_tree_memory/wr_valid
add wave sim:/tb_cross_tree_memory/wr_ready
add wave sim:/tb_cross_tree_memory/wr_bank
add wave -radix unsigned sim:/tb_cross_tree_memory/wr_node
add wave -radix unsigned sim:/tb_cross_tree_memory/wr_word
add wave -radix hexadecimal sim:/tb_cross_tree_memory/wr_data
add wave sim:/tb_cross_tree_memory/wr_error

add wave -divider READ
add wave sim:/tb_cross_tree_memory/rd_valid
add wave sim:/tb_cross_tree_memory/rd_ready
add wave sim:/tb_cross_tree_memory/rd_bank
add wave -radix unsigned sim:/tb_cross_tree_memory/rd_node
add wave -radix unsigned sim:/tb_cross_tree_memory/rd_word

add wave -divider RESPONSE
add wave sim:/tb_cross_tree_memory/rsp_valid
add wave sim:/tb_cross_tree_memory/rsp_ready
add wave -radix hexadecimal sim:/tb_cross_tree_memory/rsp_data
add wave sim:/tb_cross_tree_memory/rsp_error

add wave -divider INTERNAL
add wave sim:/tb_cross_tree_memory/dut/collision
add wave sim:/tb_cross_tree_memory/dut/wr_fire
add wave sim:/tb_cross_tree_memory/dut/rd_fire

run -all
wave zoom full
