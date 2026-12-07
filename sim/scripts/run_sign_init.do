onerror {abort}

file mkdir results/simulation

transcript file results/simulation/sign_init_simulation.log
transcript on

puts "=== P5.4.2 SIGN INIT REGRESSION START ==="

if {![file exists work_sign_init]} {
    vlib work_sign_init
}

vmap sign_init_work work_sign_init

set f [open tb/system/sign_init_sources.txt r]

while {[gets $f src]>=0} {

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work sign_init_work $src
    } else {
        vlog -work sign_init_work $src
    }
}

close $f

vsim -onfinish stop -voptargs=+acc sign_init_work.tb_cross_sign_init

set B sim:/tb_cross_sign_init
set D $B/dut
set X $D/u_datapath/u_core

foreach s {
    clk rst_n job_id profile start
    busy done error
    in_valid in_ready in_data
    out_valid out_ready out_kind out_index out_data
} {
    log $B/$s
}

foreach s {
    state active_profile seed_len input_idx
    msg_idx derived_idx e_idx mat_idx leaf_idx
    request_owner resource_owner locked
    raw_start raw_busy raw_done
    raw_in_valid raw_in_ready
    raw_out_valid raw_out_ready raw_out_data
    sample_start sample_busy sample_done
    sample_segment sample_valid sample_ready sample_data
    mat_phase vec_start vec_cmd vec_busy vec_done
    vec_v_loaded vec_w_loaded
    vec_out_valid vec_out_ready vec_out_index vec_out_data
    seed_start seed_busy seed_done
    seed_in_valid seed_in_ready seed_in_data
    seed_out_valid seed_out_ready
    seed_out_leaf seed_out_word seed_out_data
    tree_locked accepted_start rejected_start
} {
    log $D/$s
}

foreach s {
    xof_start xof_busy xof_done
    xof_dsc xof_msg_len xof_out_len
} {
    log $X/$s
}

proc p542_group {title path radix signals} {

    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p542_wave {kind t0 t1} {

    set b sim:/tb_cross_sign_init
    set d $b/dut
    set x $d/u_datapath/u_core

    delete wave *

    switch -- $kind {

        overview {

            p542_group CONTROL $b unsigned {
                job_id busy done error
            }

            p542_group FSM $d unsigned {
                active_profile state
            }

            p542_group OWNERSHIP $d unsigned {
                resource_owner locked
            }

            p542_group SHAKE $x unsigned {
                xof_start xof_busy xof_done
            }

            p542_group FUNCTIONAL_UNITS $d unsigned {
                sample_busy vec_busy seed_busy
            }

            p542_group OUTPUT $b unsigned {
                out_kind out_valid out_ready
            }
        }

        derive {

            p542_group CONTROL $d unsigned {
                state seed_len msg_idx derived_idx
            }

            p542_group SHAKE $x unsigned {
                xof_start xof_busy xof_done
                xof_dsc xof_msg_len xof_out_len
            }

            p542_group OUTPUT $d binary {
                raw_out_valid raw_out_ready
            }

            p542_group DATA $d hex {
                raw_out_data
            }
        }

        matrix {

            p542_group CONTROL $d unsigned {
                state active_profile mat_phase
            }

            p542_group SAMPLING $d unsigned {
                sample_segment sample_valid
                sample_ready sample_data
            }

            p542_group VECTOR $d unsigned {
                vec_start vec_cmd vec_busy vec_done
                vec_v_loaded vec_w_loaded
            }

            p542_group OUTPUT $b unsigned {
                out_kind out_index out_valid out_ready
            }
        }

        expand {

            p542_group CONTROL $d unsigned {
                state active_profile vec_cmd
                vec_w_loaded vec_busy
            }

            p542_group VECTOR $d unsigned {
                vec_out_index vec_out_data
                vec_out_valid vec_out_ready
            }

            p542_group OUTPUT $b unsigned {
                out_kind out_index out_valid
                out_ready out_data
            }
        }

        seed {

            p542_group CONTROL $d unsigned {
                state seed_start seed_busy
                tree_locked resource_owner
            }

            p542_group INPUT $d unsigned {
                msg_idx seed_in_valid seed_in_ready
            }

            p542_group RNG_DATA $d hex {
                seed_in_data
            }

            p542_group SHARED_SHAKE $x unsigned {
                xof_start xof_busy xof_done
                xof_dsc xof_msg_len xof_out_len
            }
        }

        leaf {

            p542_group CONTROL $b binary {
                clk busy
            }

            p542_group TREE $d unsigned {
                state seed_out_leaf seed_out_word
            }

            p542_group HANDSHAKE $d binary {
                seed_out_valid seed_out_ready
            }

            p542_group OUTPUT $b unsigned {
                out_kind out_index out_valid out_ready
            }

            p542_group SEED_DATA $b hex {
                out_data
            }
        }

        default {
            error "Use overview, derive, matrix, expand, seed or leaf"
        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

proc p542_show {kind} {

    set f [open results/simulation/sign_init_simulation.log r]
    set content [read $f]
    close $f

    set found 0

    foreach line [split $content "\n"] {

        if {[regexp {WAVE ([a-z]+) \{([0-9]+ ns)\} \{([0-9]+ ns)\}} \
                    $line dummy name a b]} {

            if {$name eq $kind} {
                set t0 $a
                set t1 $b
                set found 1
            }
        }
    }

    if {!$found} {
        error "No wave marker found; use p542_wave with transcript times"
    }

    p542_wave $kind $t0 $t1
}

view wave

p542_wave overview {0 ns} {1000 ns}

run -all
