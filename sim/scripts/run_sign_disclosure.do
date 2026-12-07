onerror {abort}
catch {quit -sim}

file mkdir results/simulation

transcript file results/simulation/sign_disclosure_simulation.log
transcript on

puts "=== P5.4.6 DISCLOSURE REGRESSION START ==="

if {![file exists work_sign_disclosure]} {
    vlib work_sign_disclosure
}

vmap disclosure_work work_sign_disclosure

set f [open tb/system/sign_disclosure_sources.txt r]

while {[gets $f src]>=0} {
    set src [string trim $src]

    if {$src eq ""} {continue}

    if {[file extension $src] eq ".sv"} {
        vlog -sv -work disclosure_work $src
    } else {
        vlog -work disclosure_work $src
    }
}

close $f

vsim -onfinish stop -voptargs=+acc \
    disclosure_work.tb_cross_sign_disclosure

run -all
quit -sim

transcript file results/simulation/sign_disclosure_wave.log

set f [open results/simulation/sign_disclosure_simulation.log r]
set logtext [read $f]
close $f

if {[string first "PASS P5.4.6 CROSS seed path and Merkle proof regression" $logtext]<0} {
    error "Full disclosure regression failed"
}

vsim -onfinish stop -voptargs=+acc \
    disclosure_work.tb_cross_sign_disclosure +WAVE_ONLY

set B sim:/tb_cross_sign_disclosure
set D $B/dut
set S $D/u_tree/u_fabric/u_seed
set M $D/u_tree/u_fabric/u_merkle
set P $D/u_tree/u_fabric/u_disclosure

foreach s {
    clk rst_n case_id pid start busy done error
    in_data in_valid in_ready
    out_kind out_index out_data out_valid out_ready
} {
    log $B/$s
}

foreach s {
    state active_profile t w cap s
    challenge_idx weight_count feed_idx
    proof_phase out_count path_count proof_count
    locked resource_owner
    seed_start seed_busy seed_done seed_words_seen
    merkle_start merkle_busy merkle_done root_words_seen
    disclosure_start disclosure_op
    disclosure_busy disclosure_done
    disclosure_challenge_valid disclosure_challenge_ready
    mask_bit disclosure_out_node disclosure_out_word
    disclosure_published_count
    xof_start xof_busy xof_done
    xof_msg_len xof_out_len xof_dsc
} {
    log $D/$s
}

foreach s {
    state parent_node child_node word_index
    mem_wr_valid mem_wr_bank
    mem_wr_node mem_wr_word mem_wr_data
} {
    log $S/$s
}

foreach s {
    state parent_node child_node bytes_left hash_word
    mem_wr_valid mem_wr_bank
    mem_wr_node mem_wr_word mem_wr_data
} {
    log $M/$s
}

foreach s {
    state phase scan_node flag_left flag_right
    father_addr payload_used target_words
    mem_rd_valid mem_rd_bank mem_rd_node mem_rd_word
} {
    log $P/$s
}

proc p546_group {title path radix signals} {
    add wave -divider $title

    foreach s $signals {
        add wave -radix $radix $path/$s
    }
}

proc p546_wave {kind t0 t1} {

    set b sim:/tb_cross_sign_disclosure
    set d $b/dut
    set s $d/u_tree/u_fabric/u_seed
    set m $d/u_tree/u_fabric/u_merkle
    set p $d/u_tree/u_fabric/u_disclosure

    delete wave *

    switch -- $kind {

        overview {
            p546_group CONTROL $b unsigned {case_id pid}
            p546_group STATUS $b binary {busy done error}
            p546_group FSM $d unsigned {state resource_owner}
            p546_group CLIENTS $d binary {
                locked seed_busy merkle_busy disclosure_busy
            }
            p546_group COUNTS $d unsigned {
                seed_words_seen root_words_seen out_count
            }
            p546_group OUTPUT $b binary {
                out_kind out_valid out_ready
            }
        }

        mask {
            p546_group CLOCK $b binary {clk}
            p546_group FSM $d unsigned {
                state t w challenge_idx weight_count
            }
            p546_group INPUT $b hex {in_data}
            p546_group HANDSHAKE $b binary {
                in_valid in_ready
            }
        }

        seed {
            p546_group CONTROL $d unsigned {
                state resource_owner
            }
            p546_group SHAKE $d binary {
                xof_start xof_busy xof_done
            }
            p546_group CONFIG $d unsigned {
                xof_dsc xof_msg_len xof_out_len
            }
            p546_group SEED $s unsigned {
                state parent_node child_node word_index
            }
            p546_group RAM $s unsigned {
                mem_wr_node mem_wr_word
            }
            p546_group WRITE $s binary {
                mem_wr_valid mem_wr_bank
            }
            p546_group DATA $s hex {mem_wr_data}
        }

        merkle {
            p546_group CONTROL $d unsigned {
                state resource_owner
            }
            p546_group SHAKE $d binary {
                xof_start xof_busy xof_done
            }
            p546_group CONFIG $d unsigned {
                xof_dsc xof_msg_len xof_out_len
            }
            p546_group MERKLE $m unsigned {
                state parent_node child_node bytes_left hash_word
            }
            p546_group RAM $m unsigned {
                mem_wr_node mem_wr_word
            }
            p546_group WRITE $m binary {
                mem_wr_valid mem_wr_bank
            }
            p546_group DATA $m hex {mem_wr_data}
        }

        replay {
            p546_group CLOCK $b binary {clk}
            p546_group CONTROL $d unsigned {
                state disclosure_op challenge_idx
            }
            p546_group REPLAY $d binary {
                mask_bit
                disclosure_challenge_valid
                disclosure_challenge_ready
            }
            p546_group DISCLOSURE $p unsigned {
                state phase scan_node
            }
        }

        path -
        proof {
            p546_group CONTROL $d unsigned {
                state resource_owner disclosure_op
            }
            p546_group DISCLOSURE $p unsigned {
                state phase scan_node
            }
            p546_group FLAGS $p binary {
                flag_left flag_right
            }
            p546_group ADDRESS $d unsigned {
                disclosure_out_node
                disclosure_out_word
                disclosure_published_count
            }
            p546_group OUTPUT $b unsigned {
                out_kind out_index
            }
            p546_group DATA $b hex {out_data}
            p546_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        pad -
        stall {
            p546_group CLOCK $b binary {clk}
            p546_group CONTROL $d unsigned {
                state disclosure_out_node out_count
            }
            p546_group DISCLOSURE $p unsigned {
                state payload_used target_words
            }
            p546_group OUTPUT $b unsigned {
                out_kind out_index
            }
            p546_group DATA $b hex {out_data}
            p546_group HANDSHAKE $b binary {
                out_valid out_ready
            }
        }

        default {
            error "Use overview, mask, seed, merkle, replay, path, proof, pad, stall"
        }
    }

    configure wave -signalnamewidth 1

    WaveRestoreZoom $t0 $t1
}

proc p546_show {kind} {

    set f [open results/simulation/sign_disclosure_wave.log r]
    set logtext [read $f]
    close $f

    set pattern [format {WAVE %s \{([0-9]+ ns)\} \{([0-9]+ ns)\}} $kind]

    set found [regexp -all -inline $pattern $logtext]

    if {[llength $found]<3} {
        error "No waveform marker"
    }

    p546_wave $kind [lindex $found end-1] [lindex $found end]
}

view wave

run -all

p546_show overview
