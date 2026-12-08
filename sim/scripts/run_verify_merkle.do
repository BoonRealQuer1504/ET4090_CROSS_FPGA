onerror {quit -f -code 1}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_merkle_simulation.log
transcript on

if {![file exists work_verify_merkle]} {
    vlib work_verify_merkle
}

vmap verify_merkle_work work_verify_merkle

set f [open tb/system/verify_merkle_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_merkle_work $src
    } else {
        vlog -work verify_merkle_work $src
    }
}

close $f

vsim -onfinish stop verify_merkle_work.tb_cross_verify_merkle

run -all

quit -sim

set f [open results/simulation/verify_merkle_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.5 CROSS Verify Merkle root reconstruction regression" $result]<0} {
    error "Verify Merkle reconstruction regression failed"
}

quit -f -code 0
