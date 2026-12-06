import re

from gen_system_clients import (
    ROOT, RTL, TB, Q, ports, read, write
)

from gen_system_tb import sources

def generate():
    hp=ports(read(RTL/"cross_system_core.v"))[1]

    src=sources()

    for s in src:
        if not (ROOT/s).is_file():
            raise FileNotFoundError(s)

    qsf=read(
        "quartus/tree/cross_tree_unit_eval/cross_tree_unit_eval.qsf"
    ).splitlines()

    qsf=[
        l.replace(
            "cross_tree_unit",
            "cross_system_core"
        )
        for l in qsf
        if not re.search(
            r"VERILOG_FILE|VIRTUAL_PIN",
            l
        )
    ]

    qsf += [
        f'set_global_assignment -name VERILOG_FILE "../../../{s}"'
        for s in src
    ]

    for d,w,n in hp:
        if n=="clk":
            continue

        pins=[n] if not w else [
            f"{n}[{i}]"
            for i in range(
                int(w[1:w.index(':')])+1
            )
        ]

        qsf.extend(
            f"set_instance_assignment -name VIRTUAL_PIN ON -to {pin}"
            for pin in pins
        )

    write(
        Q/"cross_system_core_eval.qsf",
        "\n".join(qsf)+"\n"
    )

    write(
        Q/"cross_system_core_eval.qpf",
        'PROJECT_REVISION = "cross_system_core_eval"\n'
    )

    write(
        Q/"cross_system_core_eval.sdc",
        read(
            "quartus/tree/cross_tree_unit_eval/cross_tree_unit_eval.sdc"
        )
    )

    print("PASS: Quartus evaluation project generated")
    print("PASS: target EP4CE115F29C7, 50 MHz clock")

if __name__=="__main__":
    generate()
