onerror {quit -f -code 1}
catch {quit -sim}
file mkdir results/simulation
transcript file results/simulation/verify_round_open_simulation.log
transcript on
if {![file exists work_verify_round_open]} {vlib work_verify_round_open}
vmap verify_round_open_work work_verify_round_open
set f [open tb/system/verify_round_open_sources.txt r]
while {[gets $f src]>=0} {
    set src [string trim $src]
    if {$src eq ""} {continue}
    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_round_open_work $src
    } else {
        vlog -work verify_round_open_work $src
    }
}
close $f
vsim -onfinish stop verify_round_open_work.tb_cross_verify_round_open
run -all
quit -sim
set f [open results/simulation/verify_round_open_simulation.log r]
set result [read $f]
close $f
if {[string first "PASS P5.5.4a CROSS Verify disclosed round regression" $result]<0} {
    error "Verify disclosed round regression failed"
}
quit -f -code 0
