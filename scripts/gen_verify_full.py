import json
import re
from pathlib import Path

R = Path(__file__).resolve().parents[1]
REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"


def read(p):
    return (R/p).read_text(encoding="utf-8")


def write(p, s):
    p = R/p
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(s, encoding="utf-8")


# Shared SHAKE interface.
X_IN = (
    "rst_n:1 start:1 mode_shake256:1 "
    "msg_len:18 out_len:16 dsc:16 "
    "in_data:8 in_valid:1 out_ready:1"
)
X_OUT = (
    "in_ready:1 out_data:8 out_valid:1 "
    "busy:1 done:1 error:1"
)

# Shared tree memory interface.
M_IN = (
    "rst_n:1 wr_valid:1 wr_bank:1 "
    "wr_node:11 wr_word:4 wr_data:32 "
    "rd_valid:1 rd_bank:1 rd_node:11 "
    "rd_word:4 rsp_ready:1"
)
M_OUT = (
    "wr_ready:1 wr_error:1 rd_ready:1 "
    "rsp_valid:1 rsp_data:32 rsp_error:1"
)

# Shared vector engine interface.
V_IN = (
    "rst_n:1 start:1 cmd:3 profile:5 "
    "field_sel:2 length:8 in_a:9 in_b:9 "
    "in_valid:1 out_ready:1"
)
V_OUT = (
    "in_ready:1 out_data:9 out_index:8 "
    "out_valid:1 busy:1 done:1 error:1 "
    "v_loaded:1 w_loaded:1"
)


def schema(a, b):
    return {
        k: (d, int(n))
        for d, s in (("in", a), ("out", b))
        for k, n in (x.split(":") for x in s.split())
    }


buses = dict(
    x=schema(X_IN, X_OUT),
    m=schema(M_IN, M_OUT),
    v=schema(V_IN, V_OUT)
)


def width(n):
    return f"[{n-1}:0] " if n > 1 else ""


def inst(mod, name, ports):
    return (
        f"{mod} {name}(\n"
        + ",\n".join(f" .{k}({v})" for k, v in ports.items())
        + "\n);\n"
    )


# Export an existing hardware instance as client bus ports.
def export(src, typ, bus):
    pattern = rf"\b{typ}\s+\w+\s*\((.*?)\)\s*;"
    hits = list(re.finditer(pattern, src, re.S))
    assert len(hits) == 1, (typ, len(hits))

    h = hits[0]

    ports = dict(re.findall(
        r"\.(\w+)\s*\((.*?)\)\s*(?:,|$)",
        h[1], re.S
    ))

    ports = {k: v.strip() for k, v in ports.items()}

    assert set(buses[bus]) <= set(ports), (
        typ, set(buses[bus]) - set(ports)
    )

    src = src[:h.start()] + src[h.end():]

    decl = []
    assign = []
    mapping = {}

    for k, (d, n) in buses[bus].items():
        val = ports[k]

        if not val:
            continue

        pin = f"bus_{bus}_{k}"

        decl.append(
            f"{'output' if d == 'in' else 'input'} "
            f"wire {width(n)}{pin}"
        )

        if bus == "x" and k == "msg_len":
            assign.append(
                f"wire [15:0] compat_{pin} = {val};"
            )
            val = "{2'b0,compat_" + pin + "}"

        assign.append(
            f"assign {pin}={val};"
            if d == "in" else
            f"assign {val}={pin};"
        )

        mapping[bus, k] = pin

    return src, decl, assign, mapping


clients = {}

stages = {
    "fr": "FRONT",
    "sd": "SEED",
    "mk": "MERKLE",
    "op": "OCTX|OPEN",
    "hi": "HCTX|HIDDEN",
    "pk": "PKEXP",
    "dg": "DIGEST"
}

# Convert previously validated standalone modules.
for tag, name in (
    ("fr", "frontend"),
    ("sd", "seed_rebuild"),
    ("mk", "merkle"),
    ("op", "round_open"),
    ("hi", "round_hidden")
):
    old = "cross_verify_" + name
    src = read(f"rtl/system/{old}.v")

    src = re.sub(
        r"\bmodule\s+" + old + r"\b",
        "module " + old + "_full_client",
        src,
        count=1
    )

    decl = []
    assign = []
    mapping = {}

    types = [("cross_shake_dsc", "x")]

    if tag in ("sd", "mk"):
        types += [("cross_tree_memory", "m")]

    if tag in ("op", "hi"):
        types += [("cross_vector_engine", "v")]

    for typ, bus in types:
        src, d, a, m = export(src, typ, bus)
        decl += d
        assign += a
        mapping.update(m)

    if tag in ("op", "hi"):
        src, count = re.subn(
            r"\bcross_arithmetic_unit_timing\s+"
            r"\w+\s*\([^;]*\)\s*;",
            "",
            src
        )
        assert count == 1

    i = src.index(");")
    src = src[:i] + ",\n" + ",\n".join(decl) + src[i:]

    i = src.rindex("endmodule")
    src = src[:i] + "\n" + "\n".join(assign) + "\n" + src[i:]

    mod = old + "_full_client"

    write(f"rtl/system/{mod}.v", src)
    clients[tag] = (mod, mapping)


# Public key expansion and digest already expose XOF client ports.
for tag, mod in (
    ("pk", "cross_sample_unit_v22_client"),
    ("dg", "cross_verify_digest_client")
):
    clients[tag] = (
        mod,
        {
            ("x", k): "xof_" + k
            for k in buses["x"]
            if k != "rst_n"
        }
    )


def active(tag):
    return (
        "("
        + " || ".join(
            "stage==" + s for s in stages[tag].split("|")
        )
        + ")"
    )


lines = []
connections = {}

# Route requests only from the current resource owner.
for bus, ports in buses.items():

    for k, (d, n) in ports.items():

        shared = f"shared_{bus}_{k}"
        lines.append(f"wire {width(n)}{shared};")

        terms = []

        for tag, (mod, mp) in clients.items():

            if (bus, k) not in mp:
                continue

            pin = mp[bus, k]

            if d == "in":

                wire_name = f"{tag}_{bus}_{k}"

                size = (
                    16
                    if tag == "pk" and k == "msg_len"
                    else n
                )

                lines.append(
                    f"wire {width(size)}{wire_name};"
                )

                connections.setdefault(tag, {})[pin] = wire_name

                terms.append(
                    f"{active(tag)} ? {wire_name} : "
                )

            else:
                connections.setdefault(tag, {})[pin] = (
                    f"({active(tag)} ? {shared} : {n}'d0)"
                )

        if d == "in":

            fallback = (
                "core_rst_n"
                if k == "rst_n"
                else f"{n}'d0"
            )

            if bus == "x" and k == "rst_n":
                lines.append("wire digest_abort;")

                terms.insert(
                    0,
                    "(stage==DIGEST) ? "
                    "(core_rst_n && !digest_abort) : "
                )

            lines.append(
                f"assign {shared}="
                + "".join(terms)
                + fallback
                + ";"
            )


def common(start):
    return dict(
        clk="clk",
        rst_n="core_rst_n",
        start=f"launch && {start}",
        profile="pid"
    )


maps = {}

maps["fr"] = dict(
    common("stage==FRONT"),
    pk_len="pklen",
    message_len="mlen",
    signature_len="siglen",
    in_data="in_data",
    in_valid="run && stage==FRONT && in_valid",
    in_last="in_last",
    in_ready="front_ir",
    field_data="fd",
    field_kind="fk",
    field_index="fi",
    field_response="",
    field_valid="fv",
    field_last="",
    field_ready="front_fr",
    out_data="fod",
    out_kind="fok",
    out_index="foi",
    out_valid="fo",
    out_ready="front_or",
    busy="",
    done="front_done",
    error="front_error"
)

for tag, prefix, st, lenvar in (
    ("sd", "s", "SEED", "path_len"),
    ("mk", "m", "MERKLE", "proof_len")
):
    maps[tag] = dict(
        common("stage==" + st),
        payload_words=f"{lenvar}>>2",
        in_data="feed_data",
        in_valid=f"iv && stage=={st}",
        in_ready=prefix + "_ir",
        out_data=prefix + "_data",
        out_node="",
        out_word="",
        out_valid=prefix + "_ov",
        out_ready=prefix + "_or",
        published_count="",
        busy="",
        done=prefix + "_done",
        error=prefix + "_error"
    )


for tag, prefix, ctx, st in (
    ("op", "o", "OCTX", "OPEN"),
    ("hi", "h", "HCTX", "HIDDEN")
):
    owner = f"(stage=={ctx} || stage=={st})"

    maps[tag] = dict(
        common(owner),
        load_context=f"stage=={ctx}",
        round_index="rid",
        alpha="alpha",
        in_data="feed_data[8:0]",
        in_valid=f"iv && {owner}",
        in_ready=prefix + "_ir",
        out_kind=prefix + "_kind",
        out_index=prefix + "_idx",
        out_data=prefix + "_data",
        out_valid=prefix + "_ov",
        out_ready=prefix + "_or",
        busy="",
        done=prefix + "_done",
        error=prefix + "_error",
        context_valid=prefix + "_context"
    )


maps["pk"] = dict(
    clk="clk",
    rst_n="core_rst_n",
    start="launch && stage==PKEXP",
    mode_shake256="b!=32",
    msg_len="{8'd0,b}",
    dsc="dsc_sk+16'd1",
    field0="2'd1",
    nonzero0="1'b0",
    count0="pg?{1'b0,w_words}:{1'b0,v_words}",
    budget0="pg?w_budget:v_budget",
    field1="2'd2",
    nonzero1="1'b0",
    count1="pg?{1'b0,v_words}:16'd0",
    budget1="pg?v_budget:16'd0",
    tail_len="16'd0",
    in_data="feed_data[7:0]",
    in_valid="iv && stage==PKEXP",
    in_ready="pk_ir",
    sample_data="pk_od",
    sample_valid="pk_ov",
    sample_ready="pk_or",
    sample_segment="pk_seg",
    tail_data="",
    tail_valid="",
    tail_ready="1'b1",
    busy="",
    done="pk_done",
    error="pk_error"
)


maps["dg"] = dict(
    common("stage==DIGEST"),
    checks_ok="1'b1",
    in_data="feed_data[15:0]",
    in_valid="iv && stage==DIGEST",
    in_ready="d_ir",
    out_kind="",
    out_index="",
    out_data="",
    out_valid="",
    out_ready="1'b1",
    busy="",
    done="d_done",
    error="d_error",
    verified="d_verified",
    match_cmt="d_mc",
    match_chall2="d_md",
    xof_abort="digest_abort"
)


for tag, (mod, mp) in clients.items():
    lines.append(
        inst(
            mod,
            "u_" + tag,
            dict(maps[tag], **connections[tag])
        )
    )


# Exactly one instance of each shared resource.
for bus, typ in (
    ("x", "cross_shake_dsc #(.MSG_W(18))"),
    ("m", "cross_tree_memory"),
    ("v", "cross_vector_engine")
):
    p = dict(
        clk="clk",
        **{k: f"shared_{bus}_{k}" for k in buses[bus]}
    )

    if bus == "v":

        lines += [
            "wire [1:0] af,ao;",
            "wire [8:0] aa,ab,ar;",
            "wire av;",
            "cross_arithmetic_unit_timing alu("
            "clk,af,ao,aa,ab,ar,av);"
        ]

        p.update(
            arith_field="af",
            arith_op="ao",
            arith_a="aa",
            arith_b="ab",
            arith_result="ar",
            arith_valid="av"
        )

    lines.append(inst(typ, "u_shared_" + bus, p))


write(
    "rtl/system/cross_verify_full_shared.vh",
    "\n".join(lines) + "\n"
)


# Use the existing C-validated corpus verbatim.
meta = json.loads(
    read("results/verification/verify_reference_summary.json")
)

assert meta["reference_revision"] == REV
assert len(meta["jobs"]) == 36

for i, j in enumerate(meta["jobs"]):

    assert (j["profile"], j["case"]) == (i//2, i%2)
    assert len(j["tests"]) == 11

    assert [x["expected"] for x in j["tests"]] == (
        [1] + [0]*10
    )


# Build source manifest.
src = []

skip = {
    f"rtl/system/{mod.replace('_full_client', '')}.v"
    for mod, _ in clients.values()
    if mod.endswith("_full_client")
}

skip.add("rtl/system/cross_verify_digest.v")

for name in (
    "frontend",
    "seed",
    "round_open",
    "round_hidden",
    "merkle",
    "digest"
):
    for p in read(
        f"tb/system/verify_{name}_sources.txt"
    ).splitlines():

        p = p.strip()

        if p.startswith("rtl/") and p not in skip and p not in src:
            src.append(p)


for mod, _ in clients.values():

    p = f"rtl/system/{mod}.v"

    if p not in src:
        src.append(p)


src.append("rtl/system/cross_verify_full.v")

assert all((R/p).exists() for p in src)

write(
    "tb/system/verify_full_sources.txt",
    "\n".join(src + [
        "tb/system/tb_cross_verify_full.sv"
    ]) + "\n"
)

print(
    "PASS: shared SHAKE, tree memory, vector engine; "
    "36 valid + 360 C-checked mutations available"
)
