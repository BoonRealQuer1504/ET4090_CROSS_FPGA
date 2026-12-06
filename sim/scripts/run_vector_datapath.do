onerror {abort}

file mkdir results/simulation

transcript file results/simulation/vector_datapath_simulation.log
transcript on

puts "=== P5.2 VECTOR REGRESSION START ==="

if {![file exists work_vector_datapath]} {
    vlib work_vector_datapath
}

vmap vector_work work_vector_datapath

set fp [open tb/system/vector_datapath_sources.txt r]

while {[gets $fp src] >= 0} {

    if {$src eq ""} {continue}

    if {[file extension $src] eq ".sv"} {

        vlog -sv +incdir+. -work vector_work $src

    } else {

        vlog -work vector_work $src

    }
}

close $fp

vsim -onfinish stop -voptargs=+acc vector_work.tb_cross_vector_datapath

set B sim:/tb_cross_vector_datapath

foreach s {
    clk rst_n job_id
    vec_start vec_cmd vec_profile
    vec_busy vec_done vec_error
    vec_v_loaded vec_w_loaded
    vec_in_a vec_in_b
    vec_in_valid vec_in_ready
    vec_out_index vec_out_data
    vec_out_valid vec_out_ready
} {
    log $B/$s
}

foreach s {
    state op mat_addr mat_count
    rows cols row_idx col_idx
    acc product mat_data x_data
    arith_field arith_op
    arith_a arith_b arith_result arith_valid
    tail_add
} {
    log $B/dut/u_vector/$s
}

proc p52_group {title path radix signals} {

    add wave -divider $title

    foreach s $signals {

        add wave -radix $radix $path/$s

    }
}

proc p52_wave {kind t0 t1} {

    set b sim:/tb_cross_vector_datapath
    set v $b/dut/u_vector

    delete wave *

    switch -- $kind {

        overview {

            p52_group CONTROL $b decimal {
                job_id
            }

            p52_group COMMAND $b unsigned {
                vec_profile vec_cmd
            }

            p52_group STATUS $b binary {
                vec_start vec_busy vec_done
                vec_error vec_v_loaded vec_w_loaded
            }

            p52_group INPUT $b binary {
                vec_in_valid vec_in_ready
            }

            p52_group OUTPUT $b binary {
                vec_out_valid vec_out_ready
            }

        }

        mac {

            p52_group CONTROL $b binary {
                clk vec_busy
            }

            p52_group MATRIX $v unsigned {
                state row_idx col_idx
                mat_addr x_data mat_data
            }

            p52_group SCALAR_ALU $v unsigned {
                arith_op arith_a arith_b arith_result
            }

            p52_group ACCUMULATOR $v unsigned {
                product acc
            }

        }

        output {

            p52_group CONTROL $b unsigned {
                job_id vec_cmd
            }

            p52_group OUTPUT $b binary {
                vec_out_valid vec_out_ready
            }

            p52_group DATA $b unsigned {
                vec_out_index vec_out_data
            }

            p52_group MATRIX $v unsigned {
                state col_idx row_idx acc
            }

        }

        expand {

            p52_group CONTROL $b unsigned {
                job_id vec_profile vec_cmd
            }

            p52_group STATUS $b binary {
                vec_busy vec_w_loaded
            }

            p52_group MATRIX $v unsigned {
                state rows cols row_idx col_idx
            }

            p52_group OUTPUT $b binary {
                vec_out_valid vec_out_ready
            }

            p52_group DATA $b unsigned {
                vec_out_index vec_out_data
            }

        }

        default {

            error "Use overview, mac, output, or expand"

        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

view wave

p52_wave overview {320 ns} {621320 ns}

run -all
