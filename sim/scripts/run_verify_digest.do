onerror {quit -f -code 1}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_digest_simulation.log
transcript on

if {![file exists work_verify_digest]} {
    vlib work_verify_digest
}

vmap verify_digest_work work_verify_digest

set f [open tb/system/verify_digest_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_digest_work $src
    } else {
        vlog -work verify_digest_work $src
    }
}

close $f

vsim -onfinish stop verify_digest_work.tb_cross_verify_digest

run -all

quit -sim

set f [open results/simulation/verify_digest_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.6 CROSS Verify digest recomputation regression" $result]<0} {
    error "Verify digest recomputation regression failed"
}

quit -f -code 0
