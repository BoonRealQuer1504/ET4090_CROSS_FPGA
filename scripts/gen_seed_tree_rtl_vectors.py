import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SRC = ROOT / "tb/tree/vectors/seed_tree_reference.json"
OUT = ROOT / "tb/tree/vectors/seed_tree_rtl_vectors.txt"

data = json.loads(SRC.read_text(encoding="utf-8"))

profiles = {
    p["profile"]: p
    for p in data["profiles"]
}

records = data["records"]

assert len(profiles) == 18
assert len(records) == 36

total_nodes = 0
total_leaves = 0
total_calls = 0


def words(raw):

    assert len(raw) % 4 == 0

    return [
        int.from_bytes(raw[i:i + 4], "little")
        for i in range(0, len(raw), 4)
    ]


with OUT.open("w", encoding="ascii") as f:

    f.write(f"{len(records)}\n")

    for record in records:

        pid = record["profile"]
        p = profiles[pid]

        seed_bytes = p["seed_bytes"]
        t = p["t"]
        nodes = p["nodes"]

        message = bytes.fromhex(
            record["root"] + record["salt"]
        )

        node_words = words(bytes.fromhex(
            "".join(record["nodes"])
        ))

        leaf_words = words(bytes.fromhex(
            "".join(record["leaves"])
        ))

        calls = []

        for parent, count, child, fanout in p["jobs"]:

            for i in range(count):

                calls.append((
                    parent + i,
                    fanout * seed_bytes
                ))

        assert len(message) == 3 * seed_bytes

        assert len(node_words) == (
            nodes * seed_bytes // 4
        )

        assert len(leaf_words) == (
            t * seed_bytes // 4
        )

        f.write(
            f"{pid} {record['case']} "
            f"{seed_bytes} {t} {nodes} "
            f"{len(calls)}\n"
        )

        for value in message:
            f.write(f"{value:02x}\n")

        for value in node_words:
            f.write(f"{value:08x}\n")

        for value in leaf_words:
            f.write(f"{value:08x}\n")

        for parent, length in calls:
            f.write(f"{parent} {length}\n")

        total_nodes += len(node_words)
        total_leaves += len(leaf_words)
        total_calls += len(calls)

assert total_nodes == 159644
assert total_leaves == 88676
assert total_calls == 11296

print("PASS: 36 RTL test vectors")
print(f"Expected RAM word writes: {total_nodes}")
print(f"Expected leaf word comparisons: {total_leaves}")
print(f"Expected SHAKE calls: {total_calls}")
print(f"Created: {OUT}")
