# P7.1A: Profile 9 application transport, compatible with frozen P6 R01.
# Research prototype: raw binary files; no cryptographic simulation here.
set ::P6_LIBRARY_ONLY 1
source [file join [file dirname [file normalize [info script]]] .. p6 p6_host.tcl]

namespace eval p7 {
    variable pid 9
    variable sk 32
    variable pk 54
    variable entropy 48
    variable msg 32
    variable sig 11980
}

# Convert raw binary to unsigned byte list (P6 upload format).
proc p7::to_bytes {raw} {
    binary scan $raw c* signed
    set result {}
    foreach b $signed {lappend result [expr {$b & 255}]}
    return $result
}
proc p7::read_exact {path n} {
    set f [open $path rb]
    set rc [catch {read $f [expr {$n+1}]} raw]
    close $f
    if {$rc} {error "Cannot read input file"}
    if {[string length $raw] != $n} {error "Input length must be $n bytes: $path"}
    return $raw
}
proc p7::write_new {path bytes} {
    set f [open $path {WRONLY CREAT EXCL} 0600]
    fconfigure $f -translation binary -encoding binary
    set rc [catch {puts -nonewline $f [binary format c* $bytes]} why]
    set cc [catch {close $f}]
    if {$rc || $cc} {catch {file delete -- $path}; error "Output write failed"}
}

# Return {opcode input_bytes expected_output_length label}.
# The 32-byte message is an opaque binary value; hashing is a later Host layer.
proc p7::job {mode parts} {
    variable sk; variable pk; variable entropy; variable msg; variable sig
    switch -- $mode {
        keygen {set op 0; set sizes [list $sk]; set nout [expr {$sk+$pk}]; set label KEYGEN}
        sign   {set op 1; set sizes [list $sk $entropy $msg]; set nout $sig; set label SIGN}
        verify {set op 2; set sizes [list $pk $msg $sig]; set nout 0; set label VERIFY}
        default {error "Unknown operation"}
    }
    if {[llength $parts] != [llength $sizes]} {error "Wrong number of input fields"}
    set raw ""
    foreach part $parts n $sizes {
        if {[string length $part] != $n} {error "$label input field must be $n bytes"}
        append raw $part
    }
    if {[string length $raw] > 16384 || $nout > 16384} {error "P6 buffer limit exceeded"}
    return [list $op [to_bytes $raw] $nout $label]
}

# Same register protocol as P6 run_job, but Verify reads the actual status bit.
proc p7::transaction {job {simulation 0}} {
    variable pid; variable pk; variable msg; variable sig
    lassign $job op input nout label
    set ni [llength $input]
    set begin [clock milliseconds]
    rpc 0x10 0 [expr {($pid<<2)|$op}]
    rpc 0x11 0 [expr {($pk<<16)|$msg}]
    rpc 0x12 0 $sig
    rpc 0x13 0 [expr {($nout<<16)|$ni}]
    upload $input
    rpc 0x14 0 0
    set status [wait_done]
    if {($status & 7) != 2} {error "$label core or length error: status=$status"}
    set verified [expr {($status>>3)&1}]
    if {$op != 2 && $verified != 0} {error "Unexpected verified bit for $label"}
    check [rpc 0x17 0 0] [expr {($nout<<16)|$ni}] "$label byte counts"
    set cycles [rpc 0x16 0 0]
    set output [download $nout]
    set prefix [expr {$simulation ? "MOCK_RESULT" : "RESULT"}]
    puts [format "%s %s profile=%d in=%d out=%d verified=%d cycles=%d core_ms=%.6f host_ms=%d" $prefix $label $pid $ni $nout $verified $cycles [expr {$cycles/50000.0}] [expr {[clock milliseconds]-$begin}]]
    flush stdout
    return [list $verified $output]
}

proc p7::hardware {job} {
    set hw [get_hardware_names]
    if {[llength $hw] != 1} {error "Expected exactly one JTAG cable"}
    set cable [lindex $hw 0]
    set matches {}
    foreach d [get_device_names -hardware_name $cable] {
        if {[string match -nocase *4CE115* $d] || [string match -nocase *0x020F70DD* $d]} {lappend matches $d}
    }
    if {[llength $matches] != 1} {error "Expected exactly one matching device"}
    open_device -hardware_name $cable -device_name [lindex $matches 0]
    set locked 0
    set rc [catch {
        device_lock -timeout 10000
        set locked 1
        ping
        set result [transaction $job]
    } why]
    if {$locked} {catch {device_unlock}}
    catch {close_device}
    if {$rc} {error $why}
    return $result
}

# Mock only the RPC transport; no signing or verification is performed here.
# Existing P6 upload, download and wait_done execute against this mock.
proc p7::mock_rpc {op addr data {expect 0}} {
    variable mock
    if {$expect != 0} {error "Unexpected mock status expectation"}
    switch -- [expr {$op+0}] {
        16 {set mock(header) $data; set mock(words) {}; set mock(started) 0}
        17 {set mock(lengths) $data}
        18 {set mock(siglen) $data}
        19 {set mock(counts) $data}
        1  {if {$addr != [llength $mock(words)]} {error "Mock upload order"}; lappend mock(words) $data}
        20 {set mock(started) 1}
        21 {if {!$mock(started)} {error "Mock start missing"}; return $mock(status)}
        23 {return [expr {$mock(counts)+$mock(count_fault)}]}
        22 {return 100}
        2  {return 0x83828180}
        default {error "Unexpected mock RPC: $op"}
    }
    return 0
}
proc p7::selftest {} {
    variable mock
    # Fixed dummy data, not keys to be used on hardware.
    set s [string repeat [binary format H* 80ff017f] 8]
    set e [string repeat E 48]; set m [string repeat M 32]
    set p [string repeat P 54]; set g [string repeat S 11980]
    check [to_bytes [binary format H* 0080ff7f]] {0 128 255 127} UNSIGNED_BYTES
    puts "PASS T01 binary byte conversion"
    set kg [job keygen [list $s]]
    set sg [job sign [list $s $e $m]]
    set vf [job verify [list $p $m $g]]
    check [lindex $kg 2] 86 KG_OUTPUT
    check [lindex $sg 1] [to_bytes "$s$e$m"] SIGN_LAYOUT
    check [lindex $vf 1] [to_bytes "$p$m$g"] VERIFY_LAYOUT
    check [llength [lindex $vf 1]] 12066 VERIFY_INPUT
    puts "PASS T02 operation layouts"
    if {![catch {job sign [list $s $e "short"]}]} {error "Length guard failed"}
    if {![catch {job verify [list $p $m]}]} {error "Field guard failed"}
    puts "PASS T03 invalid inputs rejected"
    rename ::rpc ::p7::real_rpc
    interp alias {} ::rpc {} ::p7::mock_rpc
    set rc [catch {
        array set mock {status 2 count_fault 0}
        lassign [transaction $kg 1] v out
        check $v 0 MOCK_KG_STATUS
        check $mock(header) 36 MOCK_HEADER
        check $mock(lengths) [expr {(54<<16)|32}] MOCK_LENGTHS
        check $mock(siglen) 11980 MOCK_SIGLEN
        check [lindex $mock(words) 0] [expr {0x7f01ff80}] MOCK_ENDIAN
        check [llength $out] 86 MOCK_OUTPUT_SIZE
        check [lrange $out 0 3] {128 129 130 131} MOCK_DOWNLOAD_ENDIAN
        puts "PASS T04 mock KeyGen transport"
        lassign [transaction $sg 1] v out
        check [llength $out] 11980 MOCK_SIGN_SIZE
        check $mock(header) 37 MOCK_SIGN_HEADER
        check [llength $mock(words)] 28 MOCK_SIGN_WORDS
        puts "PASS T05 mock Sign transport"
        set mock(status) 10
        lassign [transaction $vf 1] v out
        check $v 1 MOCK_ACCEPT
        check $mock(header) 38 MOCK_VERIFY_HEADER
        check [llength $mock(words)] 3017 MOCK_VERIFY_WORDS
        check [lindex $mock(words) end] [expr {0x5353}] MOCK_PADDING
        puts "PASS T06 mock Verify accept"
        set mock(status) 2
        lassign [transaction $vf 1] v out
        check $v 0 MOCK_REJECT
        puts "PASS T07 mock Verify reject"
        set mock(status) 6
        if {![catch {transaction $vf 1} err] || ![string match "*core or length error*" $err]} {error "Core error guard failed"}
        set mock(status) 10; set mock(count_fault) 1
        if {![catch {transaction $vf 1} err] || ![string match "*byte counts*" $err]} {error "Count error guard failed"}
        puts "PASS T08 mock system errors distinct from rejection"
    } why]
    rename ::rpc {}
    rename ::p7::real_rpc ::rpc
    if {$rc} {error $why}
    puts "PASS P7 HOST SELFTEST 8/8 (MOCK ONLY)"
    return 0
}

proc p7::main {args} {
    variable sk; variable pk; variable entropy; variable msg; variable sig
    set mode [lindex $args 0]
    switch -- $mode {
        selftest {if {[llength $args] != 1} {error "Usage: selftest"}; return [selftest]}
        keygen {
            if {[llength $args] != 3} {error "Usage: keygen seed.bin keypair.bin"}
            set dest [lindex $args 2]
            set j [job keygen [list [read_exact [lindex $args 1] $sk]]]
        }
        sign {
            if {[llength $args] != 5} {error "Usage: sign sk.bin entropy.bin message.bin signature.bin"}
            set dest [lindex $args 4]
            set j [job sign [list [read_exact [lindex $args 1] $sk] [read_exact [lindex $args 2] $entropy] [read_exact [lindex $args 3] $msg]]]
        }
        verify {
            if {[llength $args] != 4} {error "Usage: verify pk.bin message.bin signature.bin"}
            set j [job verify [list [read_exact [lindex $args 1] $pk] [read_exact [lindex $args 2] $msg] [read_exact [lindex $args 3] $sig]]]
        }
        default {error "Usage: selftest | keygen | sign | verify"}
    }
    if {[info exists dest] && [file exists $dest]} {error "Output already exists; refusing overwrite"}
    lassign [hardware $j] verified output
    if {$mode eq "verify"} {
        if {$verified} {puts "PASS P7 VERIFY VALID"; return 0}
        puts "REJECT P7 VERIFY INVALID"; return 2
    }
    write_new $dest $output
    puts "PASS P7 [string toupper $mode] TRANSPORT (not C-reference comparison)"
    return 0
}
if {[catch {p7::main {*}$argv} result]} {puts stderr "FAIL P7: $result"; exit 1}
exit $result
