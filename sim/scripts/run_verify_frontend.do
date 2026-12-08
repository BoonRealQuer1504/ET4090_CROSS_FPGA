onerror {quit -f -code 1}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_frontend_simulation.log
transcript on

if {![file exists work_verify_frontend]} {
    vlib work_verify_frontend
}

vmap verify_frontend_work work_verify_frontend

set f [open tb/system/verify_frontend_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_frontend_work $src
    } else {
        vlog -work verify_frontend_work $src
    }
}

close $f

vsim -onfinish stop verify_frontend_work.tb_cross_verify_frontend

run -all

quit -sim

set f [open results/simulation/verify_frontend_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.2b CROSS Verify challenge frontend regression" $result]<0} {
    error "Verify frontend regression failed"
}

quit -f -code 0
