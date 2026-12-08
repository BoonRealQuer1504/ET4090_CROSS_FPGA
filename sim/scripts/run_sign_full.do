onerror {abort}
catch {quit -sim}

set mode full
if {[info exists 1]} {set mode $1}

set opts {}
set label $mode

switch -- $mode {
    quick {
        set opts {+QUICK}
    }
    full {}
    profile {
        if {![info exists 2] || ![string is integer -strict $2] || $2<0 || $2>=18} {
            error "profile 0..17"
        }
        set label profile$2
        set opts [list +PROFILE=$2]
    }
    case {
        if {![info exists 2] || ![string is integer -strict $2] || $2<0 || $2>=36} {
            error "case 0..35"
        }
        set label case$2
        set opts [list +CASE_ID=$2]
    }
    default {
        error "Use quick, full, profile N or case N"
    }
}

file mkdir results/simulation
set log results/simulation/sign_full_${label}.log

transcript file $log
transcript on
puts "=== P5.4.8 SIGN FULL START ==="

if {![file exists work_sign_full]} {
    vlib work_sign_full
}

vmap full_work work_sign_full

set f [open tb/system/sign_full_sources.txt r]

while {[gets $f src]>=0} {
    set src [string trim $src]

    if {$src eq ""} {continue}

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work full_work +incdir+rtl/system $src
    } else {
        vlog -work full_work +incdir+rtl/system $src
    }
}

close $f

eval [concat [list vsim -onfinish stop full_work.tb_cross_sign_full] $opts]

run -all
quit -sim

set f [open $log r]
set result [read $f]
close $f

if {[string first "PASS full-sign cases=" $result]<0} {
    error "Sign regression failed"
}
