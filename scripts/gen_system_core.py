from gen_system_clients import (
    ROOT, RTL, SAMPLE, CHALL, TREE, ARITH,
    SHAKE_PORTS, REQ, RSP, ports, read, write,
    portstr, inst
)
import re

def top():
    specs=[]
    for source in (SAMPLE, CHALL, TREE):
        hdr, original = ports(read(source))
        name = hdr[1] + "_client"

        chdr, actual = ports(read(RTL / (name+".v")))

        external = [
            ("output" if d=="input" else "input", w, "xof_"+n)
            for d,w,n in SHAKE_PORTS
        ]

        if chdr[1] != name or actual != original + external:
            raise ValueError("Client interface mismatch: " + name)

        specs.append((name, original))

    hp=[
        ("input","","clk"),
        ("input","","rst_n"),
        ("input","[1:0]","request_owner"),
        ("output","[1:0]","resource_owner"),
        ("output","","locked"),
        ("output","[3:0]","accepted_start"),
        ("output","[3:0]","rejected_start")
    ]

    blocks=[]
    prefix=["sample","challenge","tree"]

    tree_start={
        "seed_start":
            "tree_accept && (tree_request_owner == 2'd0) && seed_start",
        "merkle_start":
            "tree_accept && (tree_request_owner == 2'd1) && merkle_start",
        "disclosure_start":
            "tree_accept && (tree_request_owner == 2'd2) && disclosure_start"
    }

    for idx,(mod,ps) in enumerate(specs):
        pre=prefix[idx]
        con={}

        for d,w,n in ps:
            if n in ("clk","rst_n"):
                con[n]=n
                continue

            if idx==2:
                pin="tree_"+n if n in (
                    "request_owner","resource_owner","locked"
                ) else n

            elif idx==0 and n.startswith("sample_"):
                pin=n

            else:
                pin=pre+"_"+n

            hp.append((d,w,pin))

            con[n]=(
                f"accepted_start[{idx}]"
                if n=="start"
                else tree_start.get(n,pin)
            )

        for d,w,n in SHAKE_PORTS:
            con["xof_"+n]=f"{pre}_xof_{n}"

        blocks.append(inst(mod,"u_"+pre,con))

    for d,w,n in SHAKE_PORTS:
        hp.append((d,w,"raw_"+n))

    ar=ports(read(ARITH))[1]
    acon={}

    for d,w,n in ar:
        pin=n if n=="clk" else "arith_"+n
        if n!="clk":
            hp.append((d,w,pin))
        acon[n]=pin

    blocks.append(
        inst(
            "cross_arithmetic_unit_timing",
            "u_arithmetic",
            acon
        )
    )

    if len({n for _,_,n in hp})!=len(hp):
        raise ValueError("Duplicate top port")

    o=[
        "// Generated P5.1 system; one SHAKE core, one retained tree memory.\n",
        "module cross_system_core (\n"
        +",\n".join(portstr(p) for p in hp)
        +"\n);\n"
    ]

    o.append("""
reg [1:0] owner_reg;
reg locked_reg;
reg abort_shake;

wire selected_done;
wire xof_busy;

wire tree_requested =
       (tree_request_owner == 2'd0 && seed_start)
    || (tree_request_owner == 2'd1 && merkle_start)
    || (tree_request_owner == 2'd2 && disclosure_start);

wire [3:0] request_bits = {
    raw_start,
    (seed_start || merkle_start || disclosure_start),
    challenge_start,
    sample_start
};

wire requested = (request_owner == 2'd2)
               ? tree_requested
               : request_bits[request_owner];

wire accept = rst_n && !locked_reg && !xof_busy && requested;

assign accepted_start = accept
                      ? (4'b0001 << request_owner)
                      : 4'b0000;

assign rejected_start = rst_n
                      ? request_bits & ~accepted_start
                      : 4'b0000;

assign resource_owner = locked_reg
                      ? owner_reg
                      : request_owner;

assign locked = locked_reg;

wire tree_accept = accepted_start[2];
wire route = rst_n && (locked_reg || accept) && !abort_shake;

assign selected_done =
    (owner_reg == 2'd0) ? sample_done :
    (owner_reg == 2'd1) ? challenge_done :
    (owner_reg == 2'd2) ?
        (seed_done || merkle_done || disclosure_done) :
    raw_done;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        owner_reg <= 2'd0;
        locked_reg <= 1'b0;
        abort_shake <= 1'b0;
    end else if (abort_shake) begin
        abort_shake <= 1'b0;
        locked_reg <= 1'b0;
    end else if (locked_reg && selected_done) begin
        if (xof_busy)
            abort_shake <= 1'b1;
        else
            locked_reg <= 1'b0;
    end else if (accept) begin
        owner_reg <= request_owner;
        locked_reg <= 1'b1;
    end
end
""")

    for w,n in REQ+RSP:
        if n!="busy":
            o.append(f"wire {w} xof_{n};")
        for pre in prefix:
            o.append(f"wire {w} {pre}_xof_{n};")

    for w,n in REQ:
        raw="accepted_start[3]" if n=="start" else "raw_"+n

        o.append(
            f"assign xof_{n} = !route ? 0 : "
            f"(resource_owner == 2'd0) ? sample_xof_{n} : "
            f"(resource_owner == 2'd1) ? challenge_xof_{n} : "
            f"(resource_owner == 2'd2) ? tree_xof_{n} : {raw};"
        )

    for w,n in RSP:
        for idx,pre in enumerate(prefix+["raw"]):
            dest=(
                f"{pre}_xof_{n}" if pre!="raw"
                else f"raw_{n}"
            )
            o.append(
                f"assign {dest} = "
                f"(route && resource_owner == 2'd{idx}) "
                f"? xof_{n} : 0;"
            )

    sc={
        "clk":"clk",
        "rst_n":"rst_n && !abort_shake"
    }

    sc.update({
        n:"xof_"+n for _,_,n in SHAKE_PORTS
    })

    o+=blocks+[
        inst("cross_shake_dsc","u_shake",sc),
        "endmodule\n"
    ]

    write(RTL/"cross_system_core.v","\n".join(o))
    return hp

if __name__ == "__main__":
    top()

    source = read(RTL/"cross_system_core.v")

    assert source.count("cross_shake_dsc u_shake (") == 1
    assert source.count(
        "cross_arithmetic_unit_timing u_arithmetic ("
    ) == 1

    tree = read(RTL/"cross_tree_unit_client.v")

    assert len(re.findall(
        r"\bcross_tree_memory\s+u_memory\s*\(",
        tree
    )) == 1

    print("PASS: one shared SHAKE instance")
    print("PASS: one retained Tree Memory Unit")
    print("PASS: independent Arithmetic Unit")
