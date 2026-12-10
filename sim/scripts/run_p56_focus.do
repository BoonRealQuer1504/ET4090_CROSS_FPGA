# Run from the repository root using vsim -c -do "do sim/scripts/run_p56_focus.do".
# Separate transcript for every run. The existing quick/full reports use their own logs.
onerror {quit -f -code 1}

if {![info exists case_id]} {set case_id 0}
if {![string is integer -strict $case_id] || $case_id < 0 || $case_id >= 36} {
    error "case_id must be an integer in 0..35"
}
set manifest tb/system/pqc_system_sources.txt
foreach required [list $manifest tb/system/vectors/pqc_system.txt rtl/system/cross_pqc_system_shared.vh] {
    if {![file isfile $required]} {
        error "Missing $required. Run scripts/gen_pqc_system.py from the P5.6 repository first."
    }
}

file mkdir results/simulation
set focus_log [file join results simulation "pqc_focus_${case_id}_[clock seconds]_[pid].log"]
transcript file $focus_log
transcript on

set lib work_p56_focus
if {![file isdirectory $lib]} {vlib $lib}
vmap $lib $lib
set fd [open $manifest r]
set sources [split [read $fd] "\n"]
close $fd

# The generated P5.6 manifest lists the RTL first, followed by one SV testbench.
set rtl {}
set bench {}
foreach line $sources {
    set src [string trim $line]
    if {$src eq ""} {continue}
    if {![file isfile $src]} {error "Missing HDL source: $src"}
    switch -- [file extension $src] {
        .v  {lappend rtl $src}
        .sv {lappend bench $src}
        default {error "Unsupported source in $manifest: $src"}
    }
}
if {![llength $rtl] || ![llength $bench]} {error "Incomplete P5.6 manifest"}
vlog -work $lib +incdir+rtl/system {*}$rtl
vlog -sv -work $lib +incdir+rtl/system {*}$bench

vsim -onfinish stop ${lib}.tb_cross_pqc_system +QUICK +CASE_ID=$case_id
set started [clock milliseconds]
run -all
set elapsed_ms [expr {[clock milliseconds] - $started}]
quit -sim
transcript off
# Switching transcripts also closes the completed file before reading it.
transcript file transcript
set fd [open $focus_log r]
set result [read $fd]
close $fd

# Require the five actual transactions for the requested case. Do not count a
# shorter run, an old transcript, or a partial signature as a completed chain.
set seen {}
foreach line [split $result "\n"] {
    set line [string trim $line]
    if {[regexp {^#\s*(FAIL|\*\* (Fatal|Error):|Errors:\s*[1-9][0-9]*)} $line]} {
        error "ModelSim reported a failure. See $focus_log"
    }
    if {[regexp {^#\s*PASS case=([0-9]+) profile=([0-9]+) op=([0-9]+) variant=([0-9]+) verified=([01]) } $line -> cid profile op variant ok]} {
        if {$cid != $case_id || $profile != $case_id/2} {error "Unexpected case/profile in $focus_log"}
        lappend seen "$op/$variant/$ok"
    }
}
if {$seen ne {0/0/0 1/0/0 2/0/1 2/1/0 2/7/0}
    || ![regexp -line {^#\s*PASS keygen=1 sign=1 accepted=1 rejected=2\s*$} $result]
    || ![regexp -line {^#\s*PASS P5\.6 CROSS system integration regression\s*$} $result]} {
    error "Incomplete focused regression. See $focus_log"
}
puts [format "PASS P5.6 case %d (5 transactions), simulation %.2f seconds. Log: %s" $case_id [expr {$elapsed_ms/1000.0}] $focus_log]
quit -f -code 0
