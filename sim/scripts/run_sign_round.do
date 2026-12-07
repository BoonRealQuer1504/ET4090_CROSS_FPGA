onerror {abort}

file mkdir results/simulation

transcript file results/simulation/sign_round_simulation.log
transcript on

puts "=== P5.4.3 ROUND REGRESSION START ==="

if {![file exists work_sign_round]} {
    vlib work_sign_round
}

vmap round_work work_sign_round

set fp [open tb/system/sign_round_sources.txt r]

while {[gets $fp src]>=0} {

    set src [string trim $src]

    if {$src eq ""} {continue}

    if {[file extension $src] eq ".sv"} {
        vlog -sv +incdir+. -work round_work $src
    } else {
        vlog -work round_work $src
    }
}

close $fp

vsim -onfinish stop -voptargs=+acc round_work.tb_cross_sign_round

set B sim:/tb_cross_sign_round
set D $B/dut
set V $D/u_datapath/u_vector
set X $D/u_datapath/u_core

foreach s {
    clk rst_n case_id pid rid
    start load_context
    busy done error context_valid
    in_valid in_ready in_data
    out_kind out_index out_data
    out_valid out_ready
} {
    log $B/$s
}

foreach s {
    state step active_profile active_round round_dsc
    locked resource_owner
    sample_start sample_busy
    sample_segment sample_valid sample_ready
    sample_data sample_idx
    vec_start vec_cmd vec_busy vec_done
    vec_in_a vec_in_b vec_in_valid vec_in_ready
    vec_out_data vec_out_index vec_out_valid vec_out_ready
    pack_second pack_elem pack_width
    pack_buf pack_bits pack_idx
    hash_one raw_start raw_busy raw_done
    raw_msg_len raw_in_data raw_in_valid raw_in_ready
    raw_out_data raw_out_valid raw_out_ready raw_idx
} {
    log $D/$s
}

foreach s {
    state row_idx col_idx mat_addr
    x_data mat_data
    arith_op arith_a arith_b
    arith_result acc product
} {
    log $V/$s
}

foreach s {
    xof_start xof_busy xof_done
    xof_dsc xof_msg_len xof_out_len
} {
    log $X/$s
}

proc p543_group {title path radix signals} {

    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p543_wave {kind t0 t1} {

    set b sim:/tb_cross_sign_round
    set d $b/dut
    set v $d/u_datapath/u_vector
    set x $d/u_datapath/u_core

    delete wave *

    switch -- $kind {

        overview {

            p543_group CONTROL $b unsigned {
                case_id pid rid
            }

            p543_group STATUS $b binary {
                busy done error context_valid
            }

            p543_group FSM $d unsigned {
                state step resource_owner
            }

            p543_group CLIENTS $d binary {
                locked sample_busy vec_busy raw_busy
            }

            p543_group OUTPUT $b unsigned {out_kind}

            p543_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        sample {

            p543_group CONTROL $d unsigned {
                state active_round round_dsc
            }

            p543_group SHAKE $x unsigned {
                xof_dsc xof_msg_len xof_out_len
            }

            p543_group SAMPLING $d unsigned {
                sample_segment sample_idx sample_data
            }

            p543_group HANDSHAKE $d binary {
                sample_valid sample_ready
            }

            p543_group OUTPUT $b unsigned {
                out_kind out_index out_data
            }
        }

        syndrome {

            p543_group CONTROL $b binary {clk}

            p543_group ENGINE $d unsigned {
                step vec_cmd
            }

            p543_group MATRIX $v unsigned {
                state row_idx col_idx
                mat_addr x_data mat_data
            }

            p543_group ALU $v unsigned {
                arith_op arith_a arith_b
                arith_result product acc
            }
        }

        pack {

            p543_group CONTROL $d unsigned {
                state pack_second pack_elem
                pack_width pack_bits pack_idx
            }

            p543_group BUFFER $d hex {pack_buf}

            p543_group OUTPUT $b unsigned {
                out_kind out_index
            }

            p543_group DATA $b hex {out_data}

            p543_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        hash {

            p543_group CONTROL $d unsigned {
                state active_round hash_one resource_owner
            }

            p543_group SHAKE $x binary {
                xof_start xof_busy xof_done
            }

            p543_group DSC $x unsigned {
                xof_dsc xof_msg_len xof_out_len
            }

            p543_group OUTPUT $b unsigned {
                out_kind out_index
            }

            p543_group DATA $b hex {out_data}

            p543_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        expand {

            p543_group CONTROL $d unsigned {
                active_profile step vec_cmd
            }

            p543_group MATRIX $v unsigned {
                state row_idx col_idx mat_addr
            }

            p543_group VECTOR $d unsigned {
                vec_out_index vec_out_data
            }

            p543_group HANDSHAKE $d binary {
                vec_out_valid vec_out_ready
            }

            p543_group OUTPUT $b unsigned {
                out_kind out_index out_data
            }
        }

        default {
            error "Use overview, sample, syndrome, pack, hash, expand"
        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

proc p543_show {kind} {

    set f [open results/simulation/sign_round_simulation.log r]
    set logtext [read $f]
    close $f

    set pattern [format {WAVE %s \{([0-9]+ ns)\} \{([0-9]+ ns)\}} $kind]

    set found [regexp -all -inline $pattern $logtext]

    if {[llength $found]<3} {
        error "No marker. Use p543_wave kind {start ns} {end ns}"
    }

    p543_wave $kind \
        [lindex $found end-1] \
        [lindex $found end]
}

view wave

run -all

p543_show overview
