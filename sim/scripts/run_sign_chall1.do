onerror {abort}

file mkdir results/simulation

transcript file results/simulation/sign_chall1_simulation.log
transcript on

puts "=== P5.4.4 CHALLENGE1 REGRESSION START ==="

if {![file exists work_sign_chall1]} {
    vlib work_sign_chall1
}

vmap chall1_work work_sign_chall1

set f [open tb/system/sign_chall1_sources.txt r]

while {[gets $f src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv +incdir+. -work chall1_work $src
    } else {
        vlog -work chall1_work $src
    }
}

close $f

vsim -onfinish stop -voptargs=+acc chall1_work.tb_cross_sign_chall1

set B sim:/tb_cross_sign_chall1
set D $B/dut
set X $D/u_datapath/u_core

foreach s {
    clk rst_n case_id pid start busy done error
    in_data in_valid in_ready
    out_kind out_index out_data out_valid out_ready
} {
    log $B/$s
}

foreach s {
    state phase active_profile t b budget cmt_bytes
    feed_idx out_count challenge_dsc
    locked resource_owner tree_locked tree_resource_owner
    merkle_start merkle_busy merkle_done
    merkle_in_valid merkle_in_ready
    merkle_out_data merkle_out_word
    merkle_out_valid merkle_out_ready
    raw_start raw_busy raw_done raw_msg_len
    raw_in_valid raw_in_ready
    raw_out_valid raw_out_ready
    sample_start sample_busy sample_done
    sample_data sample_valid sample_ready
} {
    log $D/$s
}

foreach s {
    xof_start xof_busy xof_done
    xof_dsc xof_msg_len xof_out_len
} {
    log $X/$s
}

proc p544_group {title path radix signals} {

    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p544_wave {kind t0 t1} {

    set b sim:/tb_cross_sign_chall1
    set d $b/dut
    set x $d/u_datapath/u_core

    delete wave *

    switch -- $kind {

        overview {

            p544_group CONTROL $b unsigned {
                case_id pid
            }

            p544_group STATUS $b binary {
                busy done error
            }

            p544_group FSM $d unsigned {
                state phase resource_owner
            }

            p544_group CLIENTS $d binary {
                locked merkle_busy raw_busy sample_busy
            }

            p544_group OUTPUT $b unsigned {
                out_kind
            }

            p544_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        root {

            p544_group CONTROL $d unsigned {
                state resource_owner tree_resource_owner
            }

            p544_group MERKLE $d binary {
                tree_locked merkle_busy merkle_done
            }

            p544_group INDEX $d unsigned {
                merkle_out_word
            }

            p544_group ROOT $d hex {
                merkle_out_data
            }

            p544_group HANDSHAKE $d binary {
                merkle_out_valid merkle_out_ready
            }

            p544_group OUTPUT $b unsigned {
                out_kind out_index
            }

            p544_group DATA $b hex {
                out_data
            }
        }

        digest {

            p544_group CONTROL $d unsigned {
                state phase feed_idx raw_msg_len
            }

            p544_group SHAKE $x binary {
                xof_start xof_busy xof_done
            }

            p544_group DSC $x unsigned {
                xof_dsc xof_msg_len xof_out_len
            }

            p544_group OUTPUT $b unsigned {
                out_kind out_index
            }

            p544_group DATA $b hex {
                out_data
            }

            p544_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        sample {

            p544_group CONTROL $d unsigned {
                state t budget challenge_dsc
            }

            p544_group SHAKE $x unsigned {
                xof_dsc xof_msg_len xof_out_len
            }

            p544_group CLIENT $d binary {
                sample_start sample_busy sample_done
            }

            p544_group OUTPUT $b unsigned {
                out_kind out_index out_data
            }

            p544_group HANDSHAKE $d binary {
                sample_valid sample_ready
            }
        }

        stall {

            p544_group CLOCK $b binary {
                clk
            }

            p544_group CONTROL $d unsigned {
                state out_count
            }

            p544_group HANDSHAKE $b binary {
                out_valid out_ready
            }

            p544_group OUTPUT $b unsigned {
                out_kind out_index out_data
            }
        }

        default {
            error "Use overview, root, digest, sample, stall"
        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

proc p544_show {kind} {

    set f [open results/simulation/sign_chall1_simulation.log r]
    set logtext [read $f]
    close $f

    set pattern [format {WAVE %s \{([0-9]+ ns)\} \{([0-9]+ ns)\}} $kind]

    set found [regexp -all -inline $pattern $logtext]

    if {[llength $found]<3} {
        error "No marker; use p544_wave kind {start ns} {end ns}"
    }

    p544_wave $kind [lindex $found end-1] [lindex $found end]
}

view wave

run -all

p544_show overview
