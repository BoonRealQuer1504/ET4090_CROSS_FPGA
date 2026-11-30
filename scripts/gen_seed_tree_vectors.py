import hashlib
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REF = Path(sys.argv[1]).resolve()

REVISION = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

OUT = ROOT / "tb/tree/vectors/seed_tree_reference.json"

PROFILES = {
    ("RSDP", 1):  (157, 256, 520),
    ("RSDP", 3):  (239, 384, 580),
    ("RSDP", 5):  (321, 512, 832),
    ("RSDPG", 1): (147, 256, 512),
    ("RSDPG", 3): (224, 268, 512),
    ("RSDPG", 5): (300, 356, 642),
}

MODES = ("SPEED", "BALANCED", "SIG_SIZE")


def make_layout(t, fast):

    if fast:
        jobs = [(0, 1, 1, 4)]
        child = 5

        for i in range(4):
            count = t // 4 + int(i < t % 4)

            jobs.append((i + 1, 1, child, count))

            child += count

        assert child == t + 5

        return t + 5, jobs, list(range(5, t + 5))

    sizes = [t]
    depths = [0]
    children = {}

    # Compact breadth-first tree.
    for parent, count in enumerate(sizes):

        if count == 1:
            continue

        left = 1 << ((count - 1).bit_length() - 1)

        first = len(sizes)

        children[parent] = (first, first + 1)

        sizes.extend((left, count - left))

        depths.extend(
            (depths[parent] + 1, depths[parent] + 1)
        )

    def dfs(node):
        if node not in children:
            return [node]

        a, b = children[node]

        return dfs(a) + dfs(b)

    jobs = []
    leaf_groups = []

    for depth in range(max(depths) + 1):

        level = [
            i for i, d in enumerate(depths)
            if d == depth
        ]

        parents = [
            i for i in level
            if i in children
        ]

        leaves = [
            i for i in level
            if i not in children
        ]

        assert parents + leaves == level

        leaf_groups.append(leaves)

        if parents:
            jobs.append(
                (
                    parents[0],
                    len(parents),
                    children[parents[0]][0],
                    2
                )
            )

    leaf_order = dfs(0)

    assert leaf_order == [
        i
        for group in reversed(leaf_groups)
        for i in group
    ]

    assert len(sizes) == 2 * t - 1
    assert len(leaf_order) == t

    return len(sizes), jobs, leaf_order


def expand(seed, salt, dsc, count, category):

    message = seed + salt + dsc.to_bytes(2, "little")

    shake = (
        hashlib.shake_128
        if category == 1
        else hashlib.shake_256
    )

    raw = shake(message).digest(count * len(seed))

    return [
        raw[i:i + len(seed)]
        for i in range(0, len(raw), len(seed))
    ]


def make_tree(root, salt, t, category, fast):

    size, jobs, leaf_order = make_layout(t, fast)

    nodes = [None] * size
    nodes[0] = root

    for parent_base, parent_count, child_base, fanout in jobs:

        for j in range(parent_count):

            parent = parent_base + j

            first_child = child_base + j * fanout

            assert nodes[parent] is not None

            outputs = expand(
                nodes[parent],
                salt,
                parent,
                fanout,
                category
            )

            for k, value in enumerate(outputs):

                assert nodes[first_child + k] is None

                nodes[first_child + k] = value

    assert all(node is not None for node in nodes)

    leaves = [nodes[i] for i in leaf_order]

    return nodes, leaves, jobs, leaf_order


def reference_revision():

    revision = subprocess.check_output(
        ["git", "-C", str(REF), "rev-parse", "HEAD"],
        text=True
    ).strip()

    if revision != REVISION:
        raise RuntimeError(
            f"Reference revision mismatch: {revision}"
        )

    subprocess.run(
        [
            "git", "-C", str(REF),
            "diff", "--quiet", "HEAD", "--",
            "Reference_Implementation"
        ],
        check=True
    )

    return revision


def build_probe(build_dir, family, category, mode):

    ref = REF / "Reference_Implementation"

    inc = ref / "include"
    lib = ref / "lib"

    gcc = shutil.which("gcc")

    if not gcc:
        raise RuntimeError("GCC not found")

    exe = build_dir / (
        f"seed_{family}_{category}_{mode}.exe"
    )

    sources = [
        ROOT / "scripts/cross_seed_tree_probe.c",
        lib / "seedtree.c",
        lib / "csprng_hash.c",
        lib / "fips202.c",
        lib / "keccakf1600.c",
    ]

    for source in sources:
        if not source.is_file():
            raise FileNotFoundError(source)

    command = [
        gcc,
        "-std=c11",
        "-O2",
        f"-D{family}=1",
        f"-DCATEGORY_{category}=1",
        f"-D{mode}=1",
        "-I", str(inc),
        *map(str, sources),
        "-o", str(exe)
    ]

    if mode == "SPEED":
        command.insert(1, "-DNO_TREES=1")

    subprocess.run(command, check=True)

    return exe


def main():

    revision = reference_revision()

    print("Reference revision:", revision)

    assert make_layout(11, False)[2] == [
        13, 14, 15, 16, 17, 18, 19, 20, 11, 12, 6
    ]

    assert make_layout(11, True)[1] == [
        (0, 1, 1, 4),
        (1, 1, 5, 3),
        (2, 1, 8, 3),
        (3, 1, 11, 3),
        (4, 1, 14, 2)
    ]

    print("PASS: directed t=11 topology tests")

    for t in range(1, 833):
        make_layout(t, False)

    print("PASS: binary layouts t=1..832")

    layouts = []
    records = []

    leaf_bytes = 0
    binary_tree_bytes = 0
    leaf_count = 0
    node_count = 0

    profile = 0

    with tempfile.TemporaryDirectory(
        prefix="cross_seed_tree_"
    ) as temp:

        build_dir = Path(temp)

        for (family, category), rounds in PROFILES.items():

            seed_bytes = {1: 16, 3: 24, 5: 32}[category]

            for mode, t in zip(MODES, rounds):

                fast = mode == "SPEED"

                exe = build_probe(
                    build_dir,
                    family,
                    category,
                    mode
                )

                size, jobs, leaf_order = make_layout(t, fast)

                layouts.append({
                    "profile": profile,
                    "family": family,
                    "category": category,
                    "mode": mode,
                    "t": t,
                    "seed_bytes": seed_bytes,
                    "nodes": size,
                    "jobs": jobs,
                    "leaf_order": leaf_order,
                })

                for case in range(2):

                    test_id = 2 * profile + case

                    root = bytes(
                        (i + 17 * test_id) & 255
                        for i in range(seed_bytes)
                    )

                    salt = bytes(
                        (0xa5 + 3 * i + 29 * test_id) & 255
                        for i in range(2 * seed_bytes)
                    )

                    lines = subprocess.check_output(
                        [str(exe), str(test_id)],
                        text=True
                    ).splitlines()

                    ref_t, ref_seed, ref_salt = map(
                        int, lines[0].split()
                    )

                    assert ref_t == t
                    assert ref_seed == seed_bytes
                    assert ref_salt == 2 * seed_bytes

                    nodes, leaves, _, _ = make_tree(
                        root, salt, t, category, fast
                    )

                    actual_leaves = b"".join(leaves)
                    expected_leaves = bytes.fromhex(lines[2])

                    if actual_leaves != expected_leaves:
                        raise AssertionError(
                            f"Leaf mismatch: profile={profile},"
                            f" case={case}"
                        )

                    leaf_bytes += len(expected_leaves)

                    if not fast:

                        expected_tree = bytes.fromhex(lines[1])

                        if b"".join(nodes) != expected_tree:
                            raise AssertionError(
                                f"Tree mismatch: profile={profile},"
                                f" case={case}"
                            )

                        binary_tree_bytes += len(expected_tree)

                    leaf_count += len(leaves)
                    node_count += len(nodes)

                    records.append({
                        "profile": profile,
                        "case": case,
                        "root": root.hex(),
                        "salt": salt.hex(),
                        "nodes": [n.hex() for n in nodes],
                        "leaves": [n.hex() for n in leaves],
                    })

                    print(
                        f"PASS profile={profile:02d} "
                        f"{family} CAT{category} {mode} "
                        f"case={case} t={t} nodes={size} "
                        f"SHAKE calls="
                        f"{sum(job[1] for job in jobs)}"
                    )

                profile += 1

    OUT.parent.mkdir(parents=True, exist_ok=True)

    OUT.write_text(
        json.dumps({
            "reference_revision": revision,
            "profiles": layouts,
            "records": records,
        }, indent=2) + "\n",
        encoding="utf-8"
    )

    print(f"PASS: {len(layouts)}/18 parameter sets")
    print(f"PASS: {len(records)}/36 reference cases")
    print(f"PASS: {leaf_count} round seeds")
    print(f"PASS: {leaf_bytes} reference leaf bytes")
    print(f"PASS: {binary_tree_bytes} reference binary-tree bytes")
    print(f"Generated model nodes: {node_count}")
    print(f"Created: {OUT}")


if __name__ == "__main__":
    main()
