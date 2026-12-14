onerror {quit -code 1}
onbreak {quit -code 1}
file mkdir results/simulation
transcript file results/simulation/p6_faults.log
if {![file exists work_p6_faults]} {vlib work_p6_faults}
vlog -sv -work work_p6_faults rtl/board/p6/cross_p6_ctrl.v tb/board/p6/tb_cross_p6_faults.sv
vsim -voptargs=+acc work_p6_faults.tb_cross_p6_faults
run 100 us
if {[examine -radix unsigned sim:/tb_cross_p6_faults/passed] != 1} {puts "FAIL P6 fault suite incomplete";quit -code 1}
quit -code 0
