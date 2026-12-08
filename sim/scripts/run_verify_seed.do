onerror {quit -f -code 1}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_seed_simulation.log
transcript on

if {![file exists work_verify_seed]} {
    vlib work_verify_seed
}

vmap verify_seed_work work_verify_seed

set f [open tb/system/verify_seed_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_seed_work $src
    } else {
        vlog -work verify_seed_work $src
    }
}

close $f

vsim -onfinish stop verify_seed_work.tb_cross_verify_seed

run -all

quit -sim

set f [open results/simulation/verify_seed_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.3 CROSS Verify seed reconstruction regression" $result]<0} {
    error "Verify seed reconstruction regression failed"
}

quit -f -code 0
