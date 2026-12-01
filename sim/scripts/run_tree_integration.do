onerror {abort}

set ROOT [pwd]

file mkdir results/simulation

transcript file results/simulation/tree_integration_simulation.log
transcript on

if {![file exists work_tree_integration]} {
    vlib work_tree_integration
}

vmap tree_integration_work work_tree_integration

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
} {
    vlog -work tree_integration_work $source
}

foreach source [glob tb/tree/integration/*_shared.v] {
    vlog -work tree_integration_work $source
}

foreach source [glob -nocomplain tb/tree/integration/*_shared.sv] {
    vlog -sv -work tree_integration_work $source
}

puts "=== TREE INTEGRATION REGRESSION START ==="

vsim -onfinish stop -voptargs=+acc \
    tree_integration_work.tb_cross_seed_tree_ctrl_shared

run -all
quit -sim

vsim -onfinish stop -voptargs=+acc \
    tree_integration_work.tb_cross_merkle_tree_ctrl_shared

run -all
quit -sim

vsim -onfinish stop -voptargs=+acc \
    tree_integration_work.tb_cross_tree_disclosure_ctrl_shared

run -all

puts "=== TREE INTEGRATION REGRESSION END ==="
