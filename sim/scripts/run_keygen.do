onerror {abort}

file mkdir results/simulation

transcript file results/simulation/keygen_simulation.log
transcript on

puts "=== P5.3 KEYGEN REGRESSION START ==="

if {![file exists work_keygen]} {
    vlib work_keygen
}

vmap keygen_work work_keygen

set f [open tb/system/keygen_sources.txt r]

while {[gets $f src]>=0} {

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work keygen_work $src
    } else {
        vlog -work keygen_work $src
    }
}

close $f

vsim -onfinish stop -voptargs=+acc keygen_work.tb_cross_keygen

set B sim:/tb_cross_keygen
set D $B/dut

foreach s {
    clk rst_n job_id profile start
    busy done error

    in_data in_valid in_ready

    out_data out_valid out_ready
    out_is_pk out_index out_last
} {
    log $B/$s
}

foreach s {
    state active_profile seed_len seed_idx
    msg_idx derived_idx dsc_sk

    raw_start raw_busy raw_done
    raw_in_valid raw_in_ready
    raw_out_data raw_out_valid raw_out_ready

    sample_start sample_busy sample_done
    sample_dsc sample_segment sample_data
    sample_valid sample_ready

    mat_phase

    vec_start vec_cmd vec_busy vec_done
    vec_v_loaded vec_w_loaded

    calc_cmd vec_out_index vec_out_data
    vec_out_valid vec_out_ready

    pack_bits pack_buf pack_idx

    locked resource_owner
} {
    log $D/$s
}

foreach s {
    xof_start xof_busy xof_done
    xof_dsc xof_msg_len xof_out_len
} {
    log $D/u_datapath/u_core/$s
}

proc p53_group {title path radix signals} {
    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p53_wave {kind t0 t1} {

    set b sim:/tb_cross_keygen
    set d $b/dut
    set x $d/u_datapath/u_core

    delete wave *

    switch -- $kind {

        overview {

            p53_group CONTROL $b unsigned {
                job_id busy done error
            }

            p53_group FSM $d unsigned {
                active_profile state
            }

            p53_group SHAKE $x unsigned {
                xof_start xof_busy xof_done xof_dsc
            }

            p53_group SAMPLER $d unsigned {
                sample_start sample_busy
                sample_done sample_segment
            }

            p53_group VECTOR $d unsigned {
                vec_start vec_cmd vec_busy vec_done
                vec_v_loaded vec_w_loaded
            }

            p53_group OUTPUT $b unsigned {
                out_valid out_ready
                out_is_pk out_last
            }
        }

        derive {

            p53_group CONTROL $d unsigned {
                state active_profile seed_len dsc_sk
            }

            p53_group SHAKE $x unsigned {
                xof_start xof_busy xof_done
                xof_dsc xof_msg_len xof_out_len
            }

            p53_group STREAM $d unsigned {
                msg_idx
                raw_in_valid raw_in_ready
                raw_out_valid raw_out_ready
                derived_idx
            }

            p53_group DATA $d hex {
                raw_out_data
            }
        }

        matrices {

            p53_group CONTROL $d unsigned {
                active_profile state locked mat_phase
            }

            p53_group SHAKE $x unsigned {
                xof_start xof_busy xof_done xof_dsc
            }

            p53_group SAMPLING $d unsigned {
                sample_segment sample_valid
                sample_ready sample_data
            }

            p53_group MATRIX_LOAD $d unsigned {
                vec_start vec_cmd vec_busy vec_done
                vec_w_loaded vec_v_loaded
            }
        }

        pack {

            p53_group CONTROL $b binary {
                clk
            }

            p53_group SYNDROME $d unsigned {
                state calc_cmd vec_out_index
                vec_out_data vec_out_valid
                vec_out_ready
            }

            p53_group PACKER $d unsigned {
                pack_bits pack_idx
            }

            p53_group DATA $d hex {
                pack_buf
            }
        }

        output {

            p53_group CONTROL $b binary {
                clk busy
            }

            p53_group OUTPUT $b binary {
                out_is_pk out_valid out_ready out_last
            }

            p53_group INDEX $b unsigned {
                out_index
            }

            p53_group BYTE $b hex {
                out_data
            }

            p53_group FSM $d unsigned {
                state
            }
        }

        default {
            error "Use overview, derive, matrices, pack or output"
        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

view wave

p53_wave overview {0 ns} {1000 ns}

run -all
