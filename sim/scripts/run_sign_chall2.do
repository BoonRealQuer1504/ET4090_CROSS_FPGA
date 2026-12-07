onerror {abort}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/sign_chall2_simulation.log
transcript on

puts "=== P5.4.5 CHALLENGE2 REGRESSION START ==="

if {![file exists work_sign_chall2]} {
    vlib work_sign_chall2
}

vmap chall2_work work_sign_chall2

set f [open tb/system/sign_chall2_sources.txt r]

while {[gets $f src]>=0} {
    set src [string trim $src]

    if {$src eq ""} {
        continue
    }

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work chall2_work $src
    } else {
        vlog -work chall2_work $src
    }
}

close $f

# Complete functional regression.
vsim -onfinish stop -voptargs=+acc chall2_work.tb_cross_sign_chall2

run -all

quit -sim

transcript file results/simulation/sign_chall2_wave.log

set f [open results/simulation/sign_chall2_simulation.log r]
set logtext [read $f]
close $f

if {[string first "PASS P5.4.5 CROSS response and Challenge 2 regression" $logtext]<0} {
    error "Full Challenge 2 regression failed"
}

# Dedicated waveform capture.
vsim -onfinish stop -voptargs=+acc chall2_work.tb_cross_sign_chall2 +WAVE_ONLY

set B sim:/tb_cross_sign_chall2
set D $B/dut
set X $D/u_xof
set S $D/u_c2/u_sampler

foreach s {
    clk rst_n case_id pid start
    busy done error
    in_data in_valid in_ready
    out_kind out_index out_data out_valid out_ready
} {
    log $B/$s
}

foreach s {
    state active_profile t w n b round_id elem
    alpha ep up exp_val product add_val y_val
    pack_buf pack_bits pack_emit
    coeff_idx packed_idx hash_input_count
    xof_start xof_busy xof_done
    xof_msg_len xof_out_len xof_dsc
    xof_in_data xof_in_valid xof_in_ready
    c2_start c2_busy c2_done c2_bit c2_index c2_valid
} {
    log $D/$s
}

foreach s {state remaining} {
    log $X/$s
}

foreach s {
    state curr dest width candidate
    reject_candidate ram_addr ram_we ram_d
} {
    log $S/$s
}

proc p545_group {title path radix signals} {
    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p545_wave {kind t0 t1} {
    set b sim:/tb_cross_sign_chall2
    set d $b/dut
    set x $d/u_xof
    set s $d/u_c2/u_sampler

    delete wave *

    switch -- $kind {
        overview {
            p545_group CONTROL $b unsigned {case_id pid}
            p545_group STATUS $b binary {busy done error}
            p545_group FSM $d unsigned {state round_id elem}
            p545_group ENGINE $d binary {xof_busy c2_busy}
            p545_group COUNT $d unsigned {coeff_idx packed_idx hash_input_count}
            p545_group OUTPUT $b unsigned {out_kind}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
        }

        arithmetic {
            p545_group CLOCK $b binary {clk}
            p545_group FSM $d unsigned {state round_id elem}
            p545_group OPERANDS $d unsigned {alpha ep up exp_val}
            p545_group ALU $d unsigned {product add_val y_val}
            p545_group OUTPUT $b unsigned {out_kind out_index out_data}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
        }

        pack {
            p545_group CONTROL $d unsigned {state elem pack_bits packed_idx}
            p545_group BUFFER $d hex {pack_buf}
            p545_group EMIT $d binary {pack_emit}
            p545_group SHAKE_DATA $d hex {xof_in_data}
            p545_group ABSORB $d binary {xof_in_valid xof_in_ready}
            p545_group OUTPUT $b unsigned {out_kind out_index out_data}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
        }

        digest {
            p545_group FSM $d unsigned {state hash_input_count}
            p545_group SHAKE $d binary {xof_start xof_busy xof_done}
            p545_group LENGTH $d unsigned {xof_msg_len xof_out_len xof_dsc}
            p545_group REMAINING $x unsigned {state remaining}
            p545_group OUTPUT $b unsigned {out_kind out_index}
            p545_group DIGEST $b hex {out_data}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
        }

        sample {
            p545_group CONTROL $d unsigned {state t w}
            p545_group SAMPLER $s unsigned {state curr dest width candidate}
            p545_group REJECTION $s binary {reject_candidate}
            p545_group RAM_ADDR $s unsigned {ram_addr}
            p545_group RAM_WRITE $s binary {ram_we ram_d}
            p545_group SHAKE $d binary {xof_busy c2_busy}
        }

        challenge {
            p545_group CONTROL $d unsigned {state t w}
            p545_group STATUS $d binary {c2_busy c2_done}
            p545_group OUTPUT $b unsigned {out_kind out_index out_data}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
        }

        stall {
            p545_group CLOCK $b binary {clk}
            p545_group FSM $d unsigned {state packed_idx pack_bits}
            p545_group BUFFER $d hex {pack_buf}
            p545_group ABSORB $d binary {xof_in_valid xof_in_ready}
            p545_group HANDSHAKE $b binary {out_valid out_ready}
            p545_group OUTPUT $b unsigned {out_kind out_index out_data}
        }

        default {
            error "Use overview, arithmetic, pack, digest, sample, challenge, stall"
        }
    }

    configure wave -signalnamewidth 1
    WaveRestoreZoom $t0 $t1
}

proc p545_show {kind} {
    set f [open results/simulation/sign_chall2_wave.log r]
    set logtext [read $f]
    close $f

    set pattern [format {WAVE %s \{([0-9]+ ns)\} \{([0-9]+ ns)\}} $kind]

    set found [regexp -all -inline $pattern $logtext]

    if {[llength $found]<3} {
        error "No waveform marker"
    }

    p545_wave $kind [lindex $found end-1] [lindex $found end]
}

view wave
run -all

p545_show overview
