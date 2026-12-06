from gen_system_clients import (
    ROOT, RTL, TB, SHAKE, ports, read, write, inst
)

def sources():
    return [
        "rtl/keccak/cross_keccak_round.v",
        "rtl/keccak/cross_keccak_f1600.v",
        "rtl/keccak/cross_shake.v",
        SHAKE,
        "rtl/memory/cross_sdp_ram.v",
        "rtl/memory/cross_tree_memory.v",
        *[
            "rtl/tree/cross_"+x+".v"
            for x in (
                "seed_layout",
                "merkle_layout",
                "disclosure_layout",
                "seed_tree_ctrl",
                "merkle_tree_ctrl",
                "tree_disclosure_ctrl",
                "tree_fabric"
            )
        ],
        "rtl/sampling/cross_fixed_sampler.v",
        "rtl/sampling/cross_fixed_weight_sampler.v",
        *[
            "rtl/arithmetic/cross_"+x+".v"
            for x in (
                "mod7",
                "mod127",
                "mod509",
                "arithmetic_unit",
                "arithmetic_unit_timing"
            )
        ],
        *[
            "rtl/system/cross_"+x+".v"
            for x in (
                "sample_unit_v22_client",
                "challenge2_unit_client",
                "tree_unit_client",
                "system_core"
            )
        ],
    ]

def generate():
    hp=ports(read(RTL/"cross_system_core.v"))[1]

    v=read(TB/"system_core_vector_params.svh").rstrip()

    decl=[]
    con={}

    for d,w,n in hp:
        decl.append(
            f"{'reg' if d=='input' else 'wire'} {w} {n}"
            +(" = 0" if d=="input" else "")
            +";"
        )
        con[n]=n

    tb=(
        "\x60timescale 1ns/1ps\n"
        "module tb_cross_system_core;\n"
        +"\n".join(decl)
        +"\nalways #5 clk = ~clk;\n"
        +inst("cross_system_core","dut",con)
        +v+"\n"
        +read("scripts/system_core_tb_body.svh")
        +"\nendmodule\n"
    )

    write(TB/"tb_cross_system_core.sv",tb)

    src=sources()

    for s in src:
        if not (ROOT/s).is_file():
            raise FileNotFoundError(s)

    do="""onerror {abort}
file mkdir results/simulation
transcript file results/simulation/system_core_simulation.log
transcript on
puts "=== P5.1 SYSTEM REGRESSION START ==="

if {![file exists work_system_core]} {
    vlib work_system_core
}

vmap system_core_work work_system_core

foreach source {
"""+ "\n".join("    "+s for s in src)+"""
} {
    vlog -work system_core_work $source
}

vlog -sv -work system_core_work tb/system/tb_cross_system_core.sv

vsim -onfinish stop -voptargs=+acc system_core_work.tb_cross_system_core

view wave

add wave -divider CONTROL

add wave -radix unsigned sim:/tb_cross_system_core/clk sim:/tb_cross_system_core/rst_n sim:/tb_cross_system_core/job sim:/tb_cross_system_core/request_owner sim:/tb_cross_system_core/resource_owner sim:/tb_cross_system_core/locked

add wave -radix binary sim:/tb_cross_system_core/accepted_start sim:/tb_cross_system_core/rejected_start

add wave -divider CLIENTS

foreach sig {sample_start sample_busy sample_done challenge_start challenge_busy challenge_done seed_start seed_busy seed_done merkle_start merkle_busy merkle_done disclosure_start disclosure_op disclosure_busy disclosure_done raw_start raw_busy raw_done} {
    add wave -radix unsigned sim:/tb_cross_system_core/$sig
}

add wave -divider SHARED_SHAKE

foreach sig {xof_start xof_busy xof_done xof_mode_shake256 xof_msg_len xof_out_len xof_dsc xof_in_valid xof_in_ready xof_out_valid xof_out_ready} {
    add wave -radix unsigned sim:/tb_cross_system_core/dut/$sig
}

add wave -divider ROOT_OUTPUT

foreach sig {disclosure_out_valid disclosure_out_ready disclosure_out_node disclosure_out_word} {
    add wave -radix unsigned sim:/tb_cross_system_core/$sig
}

add wave -radix hex sim:/tb_cross_system_core/disclosure_out_data

add wave -divider TREE_MEMORY

foreach sig {mem_wr_valid mem_wr_ready mem_wr_bank mem_wr_node mem_wr_word} {
    add wave -radix unsigned sim:/tb_cross_system_core/dut/u_tree/$sig
}

add wave -radix hex sim:/tb_cross_system_core/dut/u_tree/mem_wr_data

run -all
"""

    write("sim/scripts/run_system_core.do",do)

    write(
        TB/"system_core_sources.txt",
        "\n".join(
            src+["tb/system/tb_cross_system_core.sv"]
        )+"\n"
    )

    print("PASS: integration testbench and ModelSim script generated")

if __name__=="__main__":
    generate()
