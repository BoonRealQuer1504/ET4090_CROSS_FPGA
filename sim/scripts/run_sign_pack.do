onerror {abort}

catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/sign_pack_simulation.log
transcript on

puts "=== P5.4.7 SIGN PACK REGRESSION START ==="

if {![file exists work_sign_pack]} {
    vlib work_sign_pack
}

vmap pack_work work_sign_pack

set f [open tb/system/sign_pack_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work pack_work $src
    } else {
        vlog -work pack_work $src
    }

}

close $f

vsim -onfinish stop pack_work.tb_cross_sign_pack

run -all

quit -sim

set f [open results/simulation/sign_pack_simulation.log r]
set result [read $f]
close $f

if {[string first "PASS P5.4.7 CROSS signature packing regression" $result]<0} {
    error "Full signature regression failed"
}
