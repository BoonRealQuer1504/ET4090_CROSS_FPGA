onerror {quit -f -code 1}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/verify_parse_simulation.log
transcript on

if {![file exists work_verify_parse]} {
    vlib work_verify_parse
}

vmap verify_parse_work work_verify_parse

set f [open tb/system/verify_parse_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work verify_parse_work $src
    } else {
        vlog -work verify_parse_work $src
    }
}

close $f

vsim -onfinish stop verify_parse_work.tb_cross_verify_parse

run -all

quit -sim

set f [open results/simulation/verify_parse_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.2a CROSS Verify parser regression" $result]<0} {
    error "Verify parser regression failed"
}

quit -f -code 0
