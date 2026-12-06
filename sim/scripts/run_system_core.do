onerror {abort}
file mkdir results/simulation
transcript file results/simulation/system_core_simulation.log
transcript on
puts "=== P5.1 SYSTEM REGRESSION START ==="

if {![file exists work_system_core]} {
    vlib work_system_core
}

vmap system_core_work work_system_core

foreach source {
    rtl/keccak/cross_keccak_round.v
    rtl/keccak/cross_keccak_f1600.v
    rtl/keccak/cross_shake.v
    rtl/keccak/cross_shake_dsc.v
    rtl/memory/cross_sdp_ram.v
    rtl/memory/cross_tree_memory.v
    rtl/tree/cross_seed_layout.v
    rtl/tree/cross_merkle_layout.v
    rtl/tree/cross_disclosure_layout.v
    rtl/tree/cross_seed_tree_ctrl.v
    rtl/tree/cross_merkle_tree_ctrl.v
    rtl/tree/cross_tree_disclosure_ctrl.v
    rtl/tree/cross_tree_fabric.v
    rtl/sampling/cross_fixed_sampler.v
    rtl/sampling/cross_fixed_weight_sampler.v
    rtl/arithmetic/cross_mod7.v
    rtl/arithmetic/cross_mod127.v
    rtl/arithmetic/cross_mod509.v
    rtl/arithmetic/cross_arithmetic_unit.v
    rtl/arithmetic/cross_arithmetic_unit_timing.v
    rtl/system/cross_sample_unit_v22_client.v
    rtl/system/cross_challenge2_unit_client.v
    rtl/system/cross_tree_unit_client.v
    rtl/system/cross_system_core.v
} {
    vlog -work system_core_work $source
}

vlog -sv -work system_core_work tb/system/tb_cross_system_core.sv

vsim -onfinish stop -voptargs=+acc system_core_work.tb_cross_system_core

view wave

add wave -divider CONTROL

add wave -radix unsigned sim:/tb_cross_system_core/clk sim:/tb_cross_system_core/rst_n sim:/tb_cross_system_core/job sim:/tb_cross_system_core/request_owner sim:/tb_cross_system_core/resource_owner sim:/tb_cross_system_core/locked

add wave -radix binary sim:/tb_cross_system_core/accepted_start sim:/tb_cross_system_core/rejected_start

add wave -divider CLIENTS

foreach sig {sample_start sample_busy sample_done challenge_start challenge_busy challenge_done seed_start seed_busy seed_done merkle_start merkle_busy merkle_done disclosure_start disclosure_op disclosure_busy disclosure_done raw_start raw_busy raw_done} {
    add wave -radix unsigned sim:/tb_cross_system_core/$sig
}

add wave -divider SHARED_SHAKE

foreach sig {xof_start xof_busy xof_done xof_mode_shake256 xof_msg_len xof_out_len xof_dsc xof_in_valid xof_in_ready xof_out_valid xof_out_ready} {
    add wave -radix unsigned sim:/tb_cross_system_core/dut/$sig
}

add wave -divider ROOT_OUTPUT

foreach sig {disclosure_out_valid disclosure_out_ready disclosure_out_node disclosure_out_word} {
    add wave -radix unsigned sim:/tb_cross_system_core/$sig
}

add wave -radix hex sim:/tb_cross_system_core/disclosure_out_data

add wave -divider TREE_MEMORY

foreach sig {mem_wr_valid mem_wr_ready mem_wr_bank mem_wr_node mem_wr_word} {
    add wave -radix unsigned sim:/tb_cross_system_core/dut/u_tree/$sig
}

add wave -radix hex sim:/tb_cross_system_core/dut/u_tree/mem_wr_data

run -all
