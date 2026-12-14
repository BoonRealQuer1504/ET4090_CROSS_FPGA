# Run in repository root using quartus_stp -t scripts/p6/p6_host.tcl smoke|case ?id? ?all?
# Development only: public deterministic vectors, no production keys.
proc rd64 {} {
    device_virtual_ir_shift -instance_index 0 -ir_value 2 -no_captured_ir_value
    set s [string trim [device_virtual_dr_shift -instance_index 0 -length 64 -value_in_hex]]
    if {![regexp {^[0-9a-fA-F]{1,16}$} $s]} {error "Invalid JTAG response: $s"}
    return [expr 0x$s]
}
proc rpc {op addr data {expect 0}} {
    set old [expr {([rd64] >> 63)&1}]
    set x [format %016llx [expr {($op<<56)|($addr<<32)|($data&0xffffffff)}]]
    device_virtual_ir_shift -instance_index 0 -ir_value 1 -no_captured_ir_value
    device_virtual_dr_shift -instance_index 0 -length 64 -dr_value $x -value_in_hex -no_captured_dr_value
    set until [expr {[clock milliseconds]+10000}]
    while 1 {
        set r [rd64]
        if {(($r>>63)&1)!=$old} {break}
        if {[clock milliseconds]>$until} {error "JTAG ack timeout op=$op; press KEY0 and retry"}
        after 1
    }
    set code [expr {($r>>32)&127}]
    if {$code!=$expect} {error "JTAG RPC op=$op addr=$addr status=$code expected=$expect"}
    return [expr {$r&0xffffffff}]
}
proc check {actual expected label} {if {$actual ne $expected} {error "FAIL $label actual=$actual expected=$expected"}}
proc ping {} {check [rpc 0 0 0] [expr {0x43503631}] P6_ID; puts "PASS Virtual JTAG P6_ID"}
proc smem {addr value {mask 15}} {rpc 0x20 [expr {($mask<<19)|$addr}] $value}
proc rmem {addr} {rpc 0x21 $addr 0}
proc smoke {} {
    ping
    foreach {addr value} {0 0xaaaaaaaa 1 0x55555555 524287 0x12345678} {smem $addr $value}
    foreach {addr value} {0 0xaaaaaaaa 1 0x55555555 524287 0x12345678} {check [rmem $addr] [expr {$value}] SRAM_$addr}
    smem 0 0x11223344 5
    check [rmem 0] [expr {0xaa22aa44}] SRAM_BYTE_ENABLE
    smem 1 0xffffffff;check [rmem 1] [expr {0xffffffff}] SRAM_ONES
    smem 1 0;check [rmem 1] 0 SRAM_ZERO
    check [rmem 524287] [expr {0x12345678}] SRAM_HIGH_NO_ALIAS
    puts "PASS SRAM read/write, byte enable, high address, alias checks"
    rpc 0x10 0 [expr {(9<<2)|0}];rpc 0x13 0 4
    rpc 0x14 0 0 2
    puts "PASS missing input word rejected by wrapper"
    rpc 0x01 0 0;rpc 0x01 0 0 2
    puts "PASS duplicate input word rejected by wrapper"
    # Invalid opcode: zero payload and no output; core should finish with error.
    rpc 0x10 0 3;rpc 0x11 0 0;rpc 0x12 0 0;rpc 0x13 0 0;rpc 0x14 0 0
    set st [wait_done];check [expr {$st&6}] 6 INVALID_OPCODE
    rpc 0x10 0 [expr {31<<2}];rpc 0x14 0 0
    set st [wait_done];check [expr {$st&6}] 6 INVALID_PROFILE
    puts "PASS invalid opcode/profile rejected"
    puts "PASS P6 SMOKE"
}
proc wait_done {} {
    set until [expr {[clock milliseconds]+120000}]
    while 1 {
        set s [rpc 0x15 0 0]
        if {$s&2} {return $s}
        if {[clock milliseconds]>$until} {error "Core timeout; press KEY0 to recover"}
        after 20
    }
}
proc take {tokensVar indexVar n} {
    upvar 1 $tokensVar t $indexVar i
    set a [lrange $t $i [expr {$i+$n-1}]];incr i $n
    if {[llength $a]!=$n} {error "Truncated vectors"};return $a
}
proc bytes {tokens} {
    set out {};foreach x $tokens {if {![regexp {^[0-9a-fA-F]{1,2}$} $x]} {error "Invalid byte token"};lappend out [expr 0x$x]};return $out
}
proc get_case {id} {
    set f [open tb/system/vectors/pqc_system.txt r];set t [regexp -all -inline {\S+} [read $f]];close $f
    set i 0;check [lindex [take t i 1] 0] 36 CASE_COUNT
    for {set j 0} {$j<36} {incr j} {
        lassign [take t i 6] cid pid b np nm ns
        check $cid $j CASE_ID
        set sk [take t i $b];set pk [take t i $np];set entropy [take t i [expr {$b+$b/2}]]
        set msg [take t i $nm];set sig [take t i $ns];set mutations {}
        for {set k 0} {$k<11} {incr k} {lappend mutations [take t i 4]}
        if {$cid==$id} {return [list $pid [bytes $sk] [bytes $pk] [bytes $entropy] [bytes $msg] [bytes $sig] $mutations]}
    };error "Case not found"
}
proc upload {v} {
    set n [llength $v]
    for {set i 0} {$i<$n} {incr i 4} {
        set w 0;for {set k 0} {$k<4&&$i+$k<$n} {incr k} {set w [expr {$w|([lindex $v [expr {$i+$k}]]<<($k*8))}]}
        rpc 1 [expr {$i/4}] $w
        if {$i>0&&$i%4096==0} {puts "UPLOAD $i/$n bytes"}
    }
}
proc download {n} {
    set out {};for {set i 0} {$i<$n} {incr i 4} {
        set w [rpc 2 [expr {$i/4}] 0];for {set k 0} {$k<4&&$i+$k<$n} {incr k} {lappend out [expr {($w>>($k*8))&255}]}
        if {$i>0&&$i%4096==0} {puts "DOWNLOAD $i/$n bytes"}
    };return $out
}
proc run_job {op pid np nm ns input nout expect label} {
    set ni [llength $input];if {$ni>16384||$nout>16384} {error "16 KiB bring-up limit: input=$ni output=$nout"}
    set begin [clock milliseconds]
    rpc 0x10 0 [expr {($pid<<2)|$op}]
    rpc 0x11 0 [expr {($np<<16)|$nm}];rpc 0x12 0 $ns;rpc 0x13 0 [expr {($nout<<16)|$ni}]
    upload $input;rpc 0x14 0 0
    set status [wait_done];if {$status&4} {error "Core or length error $label status=$status"}
    check [expr {($status>>3)&1}] $expect "$label verified"
    check [rpc 0x17 0 0] [expr {($nout<<16)|$ni}] "$label byte counts"
    set cy [rpc 0x16 0 0];set output [download $nout]
    puts [format "RESULT %s profile=%d in=%d out=%d verified=%d cycles=%d core_ms=%.6f host_ms=%d" $label $pid $ni $nout $expect $cy [expr {$cy/50000.0}] [expr {[clock milliseconds]-$begin}]]
    return $output
}
proc compare_bytes {a b label} {
    check [llength $a] [llength $b] "$label length"
    for {set i 0} {$i<[llength $a]} {incr i} {if {[lindex $a $i]!=[lindex $b $i]} {error "FAIL $label byte mismatch at index $i"}}
    puts "PASS $label byte-exact ([llength $a] bytes)"
}
proc run_case {id all} {
    ping;lassign [get_case $id] pid sk pk entropy msg sig muts
    set np [llength $pk];set nm [llength $msg];set ns [llength $sig];set b [llength $sk]
    if {$np+$nm+$ns>16384||$ns>16384} {error "Case $id exceeds initial buffer; choose 18, 20 or 22"}
    set kg [run_job 0 $pid $np $nm $ns $sk [expr {$b+$np}] 0 KEYGEN]
    compare_bytes $kg [concat $sk $pk] KEYGEN
    set rsk [lrange $kg 0 [expr {$b-1}]];set rpk [lrange $kg $b end]
    set rsig [run_job 1 $pid $np $nm $ns [concat $rsk $entropy $msg] $ns 0 SIGN]
    compare_bytes $rsig $sig SIGN
    set inp [concat $rpk $msg $rsig]
    run_job 2 $pid $np $nm $ns $inp 0 1 VERIFY_VALID
    puts "PASS VERIFY_VALID"
    set seen {};set k 0
    foreach m $muts {
        lassign $m target offset xorval expect
        if {$k==0} {incr k;continue}
        if {$all eq "valid" || ($all eq "quick"&&[lsearch -exact $seen $target]>=0)} {incr k;continue}
        lappend seen $target
        switch -- $target {1 {set at $offset} 2 {set at [expr {$np+$offset}]} 3 {set at [expr {$np+$nm+$offset}]} default {error "Invalid mutation target"}}
        set altered $inp;lset altered $at [expr {[lindex $altered $at]^$xorval}]
        run_job 2 $pid $np $nm $ns $altered 0 0 VERIFY_MUTATION_$k
        puts "PASS VERIFY_MUTATION_$k target=$target offset=$offset";incr k
    }
    puts "PASS P6 CASE $id chained KeyGen Sign Verify"
}
proc main {args} {
    if {[llength $args]<1} {error "Usage: smoke | case ?id? ?all?"}
    set mode [lindex $args 0]
    set hw [get_hardware_names];if {[llength $hw]!=1} {error "Expected exactly one cable: $hw"};set cable [lindex $hw 0]
    set devices [get_device_names -hardware_name $cable];set matches {}
    foreach d $devices {if {[string match -nocase *4CE115* $d] || [string match -nocase *0x020F70DD* $d]} {lappend matches $d}}
    if {[llength $matches]!=1} {error "Expected exactly one EP4CE115: $devices"}
    puts "CABLE $cable DEVICE [lindex $matches 0]"
    open_device -hardware_name $cable -device_name [lindex $matches 0]
    set code [catch {device_lock -timeout 10000
        switch -- $mode {smoke {smoke} case {set id 18;if {[llength $args]>1} {set id [lindex $args 1]};set how [lindex $args 2];if {$how eq ""} {set how quick};if {$how ni {quick all valid}} {error "Expected quick, all or valid"};run_case $id $how} default {error "Unknown mode $mode"}}
    } msg]
    catch {device_unlock};catch {close_device}
    if {$code} {error $msg}
}
if {![info exists ::P6_LIBRARY_ONLY]} {
    if {[catch {main {*}$argv} msg]} {puts stderr "FAIL: $msg";exit 1}
    exit 0
}
