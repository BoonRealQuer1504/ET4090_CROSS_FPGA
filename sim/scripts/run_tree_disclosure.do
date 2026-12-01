onerror {abort}

if {![file exists disclosure_work]} {
    vlib disclosure_work
}

vmap disclosure_work disclosure_work

file mkdir results/simulation

transcript file results/simulation/tree_disclosure_simulation.log

vlog -work disclosure_work rtl/keccak/cross_keccak_round.v
vlog -work disclosure_work rtl/keccak/cross_keccak_f1600.v
vlog -work disclosure_work rtl/keccak/cross_shake.v
vlog -work disclosure_work rtl/keccak/cross_shake_dsc.v

vlog -work disclosure_work rtl/memory/cross_sdp_ram.v
vlog -work disclosure_work rtl/memory/cross_tree_memory.v

vlog -work disclosure_work rtl/tree/cross_disclosure_layout.v
vlog -work disclosure_work rtl/tree/cross_tree_disclosure_ctrl.v

vlog -sv -work disclosure_work tb/tree/tb_cross_tree_disclosure_ctrl.sv

vsim -onfinish stop -voptargs="+acc" disclosure_work.tb_cross_tree_disclosure_ctrl

view wave

set b /tb_cross_tree_disclosure_ctrl

add wave -divider CONTROL
add wave $b/clk
add wave $b/rst_n
add wave $b/start
add wave $b/busy
add wave $b/done
add wave $b/error
add wave -radix unsigned $b/op
add wave -radix unsigned $b/profile
add wave -radix unsigned $b/dut/state
add wave -radix unsigned $b/dut/phase

add wave -divider TREE_FLAGS
add wave -radix unsigned $b/dut/scan_node
add wave -radix unsigned $b/dut/leaf_addr
add wave -radix unsigned $b/dut/father_addr
add wave -radix unsigned $b/dut/first_child
add wave $b/dut/flag_left
add wave $b/dut/flag_right
add wave -radix unsigned $b/published_count

add wave -divider PADDING
add wave -radix unsigned $b/dut/payload_used
add wave -radix unsigned $b/dut/target_words
add wave $b/dut/pad_bad

add wave -divider SHAKE
add wave $b/shake_start
add wave $b/shake_busy
add wave $b/shake_done
add wave -radix hexadecimal $b/shake_dsc
add wave -radix unsigned $b/shake_msg_len
add wave -radix unsigned $b/shake_out_len
add wave $b/shake_in_valid
add wave $b/shake_in_ready
add wave $b/shake_out_valid
add wave $b/shake_out_ready

add wave -divider MEMORY
add wave $b/mem_wr_valid
add wave $b/mem_wr_ready
add wave $b/mem_wr_bank
add wave -radix unsigned $b/mem_wr_node
add wave -radix unsigned $b/mem_wr_word
add wave -radix hexadecimal $b/mem_wr_data

add wave -divider OUTPUT
add wave $b/out_valid
add wave $b/out_ready
add wave -radix unsigned $b/out_node
add wave -radix unsigned $b/out_word
add wave -radix hexadecimal $b/out_data

configure wave -namecolwidth 380
configure wave -valuecolwidth 100
configure wave -timelineunits ns

run -all
