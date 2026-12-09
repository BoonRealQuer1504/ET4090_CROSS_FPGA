onerror {quit -f -code 1}

catch {quit -sim}

file mkdir results/simulation

if {![info exists mode]} {
    set mode quick
}

if {$mode ni {quick full all case}} {
    error "mode must be quick, full, all or case"
}

set log results/simulation/verify_full_${mode}.log

transcript file $log
transcript on

if {![file exists work_verify_full]} {
    vlib work_verify_full
}

vmap verify_full_work work_verify_full

set f [open tb/system/verify_full_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv +incdir+rtl/system -work verify_full_work $src
    } else {
        vlog +incdir+rtl/system -work verify_full_work $src
    }
}

close $f

set opts {}

if {$mode eq "quick"} {
    lappend opts +QUICK
}

if {$mode eq "all"} {
    lappend opts +ALL
}

if {$mode eq "case"} {
    lappend opts +CASE_ID=$case_id

    if {[info exists variant]} {
        lappend opts +VARIANT=$variant
    }
}

eval vsim -onfinish stop verify_full_work.tb_cross_verify_full $opts

run -all

quit -sim

set f [open $log r]
set result [read $f]
close $f

if {[string first "PASS P5.5.7 CROSS Full Verify integration regression" $result]<0} {
    error "Full Verify integration regression failed"
}

quit -f -code 0
