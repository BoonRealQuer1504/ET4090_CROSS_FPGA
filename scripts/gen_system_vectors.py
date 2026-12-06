import hashlib
import json

from gen_system_clients import TB, REV, read, write

def loadhex(p):
    return [int(x,16) for x in read(p).split()]

def words(data):
    assert len(data)%4==0
    return [
        int.from_bytes(data[i:i+4],"little")
        for i in range(0,len(data),4)
    ]

def vectors():
    buf=[]
    constants=[]

    def add(name, values):
        values=list(values)
        constants.append(
            f"localparam integer {name}_BASE = {len(buf)}, "
            f"{name}_LEN = {len(values)};"
        )
        buf.extend(values)

    def const(name, n):
        constants.append(
            f"localparam integer {name} = {n};"
        )

    p="tb/sampling/vectors/"

    cfg=loadhex(p+"compat_sample_cases.hex")
    msgs=loadhex(p+"compat_sample_messages.hex")
    ex=loadhex(p+"compat_sample_expected.hex")
    tail=loadhex(p+"compat_sample_tail.hex")

    for j,i in enumerate([0,12]):
        c=cfg[i]
        assert not (c>>177&1)

        tag=f"SAMPLE{j}"

        constants.append(
            f"localparam [191:0] {tag}_CFG = 192'h{c:048x};"
        )

        add(
            tag+"_MSG",
            msgs[i*64:i*64+((c>>144)&65535)]
        )

        add(
            tag+"_OUT",
            ex[i*1024:i*1024+((c>>16)&65535)+(c&65535)]
        )

        add(
            tag+"_TAIL",
            tail[i*16:i*16+((c>>128)&65535)]
        )

    cfg=loadhex(p+"chall2_cases.hex")
    msgs=loadhex(p+"chall2_messages.hex")
    ex=loadhex(p+"chall2_expected.hex")

    i=4
    c=cfg[i]
    assert not(c>>81&1)

    constants.append(
        f"localparam [95:0] CHALL_CFG = 96'h{c:024x};"
    )

    add(
        "CHALL_MSG",
        msgs[i*64:i*64+((c>>64)&65535)]
    )

    add(
        "CHALL_OUT",
        ex[i*832:i*832+((c>>48)&1023)]
    )

    d=json.loads(
        read("tb/tree/vectors/tree_disclosure_reference.json")
    )

    m=json.loads(
        read("tb/tree/vectors/merkle_tree_reference.json")
    )

    assert d["reference_revision"]==m["reference_revision"]==REV

    r=next(
        r for r in d["records"]
        if r["profile"]==0 and r["case"]==0
    )

    mr=next(
        r for r in m["records"]
        if r["profile"]==0 and r["case"]==0
    )

    seed=bytes.fromhex(r["seed_nodes"])
    h=bytes.fromhex(r["hash_nodes"])

    s=r["s"]
    hw=s//2
    sw=s//4
    nodes=r["n"]
    leaf=r["leaf_order"]

    salt=bytes.fromhex(r["salt"])

    assert len(seed)==nodes*s
    assert len(h)==nodes*2*s
    assert len(salt)==2*s

    assert h.hex()==mr["nodes"]
    assert h[:2*s].hex()==mr["root"]==r["root"]

    assert b"".join(
        h[i*2*s:(i+1)*2*s] for i in leaf
    ).hex()==mr["leaves"]

    sn=[None]*nodes
    sn[0]=seed[:s]

    for parent,parents,child,fanout,_ in reversed(
        d["profiles"][0]["jobs"]
    ):
        for k in range(parents):
            parent_id=parent+k
            first=child+k*fanout

            x=hashlib.shake_128(
                sn[parent_id]
                +salt
                +parent_id.to_bytes(2,"little")
            ).digest(s*fanout)

            sn[first:first+fanout]=[
                x[z:z+s] for z in range(0,len(x),s)
            ]

    assert b"".join(sn)==seed

    const("PROFILE",0)
    const("T",r["t"])
    const("NODES",nodes)
    const("SW",sw)
    const("HW",hw)
    const("CAP",r["cap"])

    for key in ("w","pc","qc","sc","hc"):
        const(key.upper(),r[key])

    const("TREE_CALLS",len(mr["calls"]))

    add("SEED_MSG",seed[:s]+salt)
    add("SEED_NODES",words(seed))

    add(
        "SEED_LEAVES",
        words(b"".join(seed[i*s:(i+1)*s] for i in leaf))
    )

    add("HASH_LEAVES",words(bytes.fromhex(mr["leaves"])))
    add("HASH_NODES",words(h))
    add("ROOT",words(bytes.fromhex(r["root"])))
    add("SALT",words(salt))
    add("DISC_CHALL",r["challenge"])

    add("PATH",words(bytes.fromhex(r["path"])))
    add("PROOF",words(bytes.fromhex(r["proof"])))
    add("PATH_NODES",r["path_nodes"])
    add("PROOF_NODES",r["proof_nodes"])

    sel=[
        i for i,b in zip(leaf,r["challenge"])
        if b
    ]

    assert len(sel)==r["w"]

    add("REBUILD_NODES",sel)

    add(
        "REBUILD",
        words(b"".join(seed[i*s:(i+1)*s] for i in sel))
    )

    raw=b"CROSS-P5.1 independent SHAKE"

    add("RAW_MSG",raw)
    const("RAW_DSC",0xA53C)

    add(
        "RAW_OUT",
        hashlib.shake_128(raw+b"\x3c\xa5").digest(32)
    )

    assert all(0<=x<2**32 for x in buf)

    constants.append(
        f"localparam integer VECTOR_WORDS = {len(buf)};"
    )

    write(
        TB/"vectors/system_core_vectors.hex",
        "".join(f"{x:08x}\n" for x in buf)
    )

    print(
        f"PASS: vector provenance and seed expansion; "
        f"{len(buf)} words; profile 0, case 0; "
        f"sample cases 0/12, challenge case 4"
    )

    return "\n".join(constants)

if __name__ == "__main__":
    constants=vectors()

    write(
        TB/"system_core_vector_params.svh",
        constants+"\n"
    )
