onerror {quit -f -code 1}
catch {quit -sim}
file mkdir results/simulation
if {![info exists mode]} {set mode quick}
if {$mode ni {quick full case}} {error "invalid mode"}
set log results/simulation/pqc_system_${mode}.log
transcript file $log
transcript on
if {![file exists work_pqc_system]} {vlib work_pqc_system}
vmap pqc_system_work work_pqc_system
set f [open tb/system/pqc_system_sources.txt r]
while {[gets $f src]>=0} {
    set src [string trim $src]
    if {$src eq ""} {continue}
    if {[file extension $src] eq ".sv"} {
        vlog -sv +incdir+rtl/system -work pqc_system_work $src
    } else {
        vlog +incdir+rtl/system -work pqc_system_work $src
    }
}
close $f
set opts {}
if {$mode eq "quick"} {lappend opts +QUICK}
if {$mode eq "case"} {lappend opts +CASE_ID=$case_id}
eval vsim -onfinish stop pqc_system_work.tb_cross_pqc_system $opts
run -all
quit -sim
set f [open $log r]
set result [read $f]
close $f
if {[string first "PASS P5.6 CROSS system integration regression" $result]<0} {error "P5.6 regression failed"}
quit -f -code 0
