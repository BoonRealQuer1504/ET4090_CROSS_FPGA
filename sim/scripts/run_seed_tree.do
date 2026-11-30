onerror {abort}

if {![file exists seed_tree_work]} {
    vlib seed_tree_work
}

vmap seed_tree_work seed_tree_work

file mkdir results/simulation

transcript file results/simulation/seed_tree_simulation.log

vlog -work seed_tree_work rtl/keccak/cross_keccak_round.v
vlog -work seed_tree_work rtl/keccak/cross_keccak_f1600.v
vlog -work seed_tree_work rtl/keccak/cross_shake.v
vlog -work seed_tree_work rtl/keccak/cross_shake_dsc.v

vlog -work seed_tree_work rtl/memory/cross_sdp_ram.v
vlog -work seed_tree_work rtl/memory/cross_tree_memory.v

vlog -work seed_tree_work rtl/tree/cross_seed_layout.v
vlog -work seed_tree_work rtl/tree/cross_seed_tree_ctrl.v

vlog -work seed_tree_work tb/tree/tb_cross_seed_tree_ctrl.v

vsim -onfinish stop -voptargs="+acc" seed_tree_work.tb_cross_seed_tree_ctrl

add wave -divider "CONTROL"
add wave sim:/tb_cross_seed_tree_ctrl/clk
add wave sim:/tb_cross_seed_tree_ctrl/rst_n
add wave sim:/tb_cross_seed_tree_ctrl/start
add wave sim:/tb_cross_seed_tree_ctrl/busy
add wave sim:/tb_cross_seed_tree_ctrl/done
add wave sim:/tb_cross_seed_tree_ctrl/error
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/state

add wave -divider "TREE ADDRESS"
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/profile
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/step
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/parent_node
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/child_node
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/parents_left
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/dut/children_left

add wave -divider "SHAKE"
add wave sim:/tb_cross_seed_tree_ctrl/shake_start
add wave sim:/tb_cross_seed_tree_ctrl/shake_busy
add wave sim:/tb_cross_seed_tree_ctrl/shake_done
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/shake_dsc
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/shake_out_len
add wave sim:/tb_cross_seed_tree_ctrl/shake_out_valid
add wave sim:/tb_cross_seed_tree_ctrl/shake_out_ready

add wave -divider "MEMORY"
add wave sim:/tb_cross_seed_tree_ctrl/mem_wr_valid
add wave sim:/tb_cross_seed_tree_ctrl/mem_wr_ready
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/mem_wr_node
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/mem_wr_word
add wave -radix hex sim:/tb_cross_seed_tree_ctrl/mem_wr_data

add wave -divider "ROUND SEEDS"
add wave sim:/tb_cross_seed_tree_ctrl/out_valid
add wave sim:/tb_cross_seed_tree_ctrl/out_ready
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/out_leaf
add wave -radix unsigned sim:/tb_cross_seed_tree_ctrl/out_word
add wave -radix hex sim:/tb_cross_seed_tree_ctrl/out_data

configure wave -namecolwidth 320
configure wave -valuecolwidth 100

run -all
