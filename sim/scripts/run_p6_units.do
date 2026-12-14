# Run from repo root: vsim -c -do sim/scripts/run_p6_units.do
onerror {quit -code 1}
onbreak {quit -code 1}
file mkdir results/simulation
transcript file results/simulation/p6_units.log
if {![file exists work_p6_units]} {vlib work_p6_units}
vlog -sv -work work_p6_units rtl/board/p6/cross_p6_sram.v rtl/board/p6/cross_p6_mailbox.v rtl/board/p6/cross_p6_ctrl.v tb/board/p6/tb_cross_p6_sram.sv tb/board/p6/tb_cross_p6_mailbox.sv tb/board/p6/tb_cross_p6_ctrl.sv
foreach top {tb_cross_p6_sram tb_cross_p6_mailbox tb_cross_p6_ctrl} {
    vsim -voptargs=+acc work_p6_units.$top
    run 100 us
    if {[examine -radix unsigned sim:/$top/passed] != 1} {puts "FAIL $top";quit -code 1}
    quit -sim
}
puts "PASS P6 units (ideal SRAM, mailbox, mock core)"
quit -code 0
