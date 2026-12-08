onerror {quit -f -code 1}

catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_round_hidden_simulation.log
transcript on

if {![file exists work_verify_round_hidden]} {
    vlib work_verify_round_hidden
}

vmap verify_round_hidden_work work_verify_round_hidden

set f [open tb/system/verify_round_hidden_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {

        vlog -sv -work verify_round_hidden_work $src

    } else {

        vlog -work verify_round_hidden_work $src

    }
}

close $f

vsim -onfinish stop verify_round_hidden_work.tb_cross_verify_round_hidden

run -all

quit -sim

set f [open results/simulation/verify_round_hidden_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.4 CROSS Verify hidden round regression" $result]<0} {

    error "Verify hidden round regression failed"

}

quit -f -code 0
