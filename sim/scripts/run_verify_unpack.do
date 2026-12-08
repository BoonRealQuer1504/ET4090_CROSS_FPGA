onerror {quit -f -code 1}

catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_unpack_simulation.log
transcript on

if {![file exists work_verify_unpack]} {
    vlib work_verify_unpack
}

vmap verify_unpack_work work_verify_unpack

set f [open tb/system/verify_unpack_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_unpack_work $src
    } else {
        vlog -work verify_unpack_work $src
    }
}

close $f

vsim -onfinish stop verify_unpack_work.tb_cross_verify_unpack

run -all

quit -sim

set f [open results/simulation/verify_unpack_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.4b1 CROSS Verify unpack regression" $result]<0} {
    error "Verify unpack regression failed"
}

quit -f -code 0
