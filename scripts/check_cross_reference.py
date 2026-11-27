import hashlib
import json
import subprocess
import sys
from pathlib import Path
from collections import Counter

ROOT = Path(__file__).resolve().parent.parent

REVISION = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"

OUT = ROOT / "tb/sampling/vectors/cross_reference_vectors.json"


class BitReader:
    def __init__(self, data):
        self.word = int.from_bytes(data, "little")
        self.remaining = len(data) * 8

    def take(self, width):
        if width > self.remaining:
            raise RuntimeError("Randomness budget exhausted")

        value = self.word & ((1 << width) - 1)

        self.word >>= width
        self.remaining -= width

        return value


def xof(hash_bytes, message, dsc, length):
    data = message + dsc.to_bytes(2, "little")

    shake = (
        hashlib.shake_128
        if hash_bytes == 32
        else hashlib.shake_256
    )

    return shake(data).digest(length)


def nbytes(nbits):
    return (nbits + 7) // 8


def sample(data, modulus, count, offset=0):
    reader = BitReader(data)
    width = (modulus - 1).bit_length()

    result = []

    while len(result) < count:
        candidate = reader.take(width)

        if candidate < modulus:
            result.append(candidate + offset)

    return result


def shuffle(data, t, w):
    reader = BitReader(data)

    result = [1] * w + [0] * (t - w)

    for curr in range(t - 1):
        limit = t - curr
        width = (limit - 1).bit_length()

        while True:
            candidate = reader.take(width)

            if candidate < limit:
                break

        dest = curr + candidate
        result[curr], result[dest] = (
            result[dest], result[curr]
        )

    return result


def read_probe(exe, case_id):
    output = subprocess.check_output(
        [str(exe), str(case_id)],
        text=True,
        timeout=30
    )

    lines = output.strip().splitlines()

    if not lines or lines[0] != "CROSS_REF_PROBE_V1":
        raise RuntimeError(f"Invalid probe output: {exe}")

    result = dict(line.split("=", 1) for line in lines[1:])

    for name in (
        "case", "p", "z", "n", "t", "w", "zlen",
        "hash_bytes", "fp_bits", "fz_bits",
        "chall1_bits", "chall2_bits"
    ):
        result[name] = int(result[name])

    for name in ("fz", "fp", "chall1", "chall2"):
        result[name] = [
            int(x) for x in result[name].split(",")
        ]

    return result


def verify(c):
    p, z = c["p"], c["z"]
    n, t, w = c["n"], c["t"], c["w"]

    h = c["hash_bytes"]

    seed = bytes.fromhex(c["seed"])
    digest = bytes.fromhex(c["digest"])

    bz = nbytes(c["fz_bits"])
    bp = nbytes(c["fp_bits"])

    stream = xof(h, seed, 0x1234, bz + bp + 16)

    expected = {}

    expected["raw_a"] = xof(
        h, seed, 0x1234, 32
    ).hex()

    expected["raw_b"] = xof(
        h, seed, 0x1235, 32
    ).hex()

    expected["fz"] = sample(
        stream[:bz], z, c["zlen"]
    )

    expected["fp"] = sample(
        stream[bz:bz + bp], p, n
    )

    expected["tail"] = stream[bz + bp:].hex()

    stream1 = xof(
        h, digest, 3*t - 1,
        nbytes(c["chall1_bits"])
    )

    expected["chall1"] = sample(
        stream1, p - 1, t, offset=1
    )

    stream2 = xof(
        h, digest, 3*t,
        nbytes(c["chall2_bits"])
    )

    expected["chall2"] = shuffle(stream2, t, w)

    for name, value in expected.items():
        if c[name] != value:
            raise RuntimeError(
                f"FAIL case={c['case']} "
                f"p={p} t={t} object={name}"
            )

    if len(c["chall2"]) != t or sum(c["chall2"]) != w:
        raise RuntimeError("Invalid fixed-weight string")

    if c["raw_a"] == c["raw_b"]:
        raise RuntimeError("Domain separation mismatch")

    print(
        f"PASS p={p:3} z={z:3} "
        f"hash={h:2} t={t:4} case={c['case']} "
        f"Fz={bz}B Fp={bp}B weight={w} "
        f"(7 checks)"
    )


def main():
    build = Path(sys.argv[1]).resolve()

    # Check that CMake actually selected reference C.
    commands = json.loads(
        (build / "compile_commands.json").read_text()
    )

    sources = [
        entry["file"].replace("\\", "/")
        for entry in commands
        if entry["file"].endswith("csprng_hash.c")
    ]

    if not sources or any(
        "/Reference_Implementation/" not in s
        for s in sources
    ):
        raise RuntimeError("Reference source not confirmed")

    executables = sorted(
        path for path in build.rglob("*.exe")
        if b"CROSS_REF_PROBE_V1" in path.read_bytes()
    )

    if len(executables) != 18:
        raise RuntimeError(
            f"Expected 18 probe binaries, found "
            f"{len(executables)}"
        )

    records = []
    keys = set()
    groups = Counter()

    for exe in executables:
        for case_id in range(2):
            record = read_probe(exe, case_id)
            verify(record)

            record["target"] = exe.stem
            records.append(record)

            if case_id == 0:
                key = (
                    record["p"], record["hash_bytes"],
                    record["n"], record["t"], record["w"]
                )

                keys.add(key)
                groups[(record["p"],
                        record["hash_bytes"])] += 1

    if len(keys) != 18:
        raise RuntimeError("Duplicate parameter sets")

    for p in (127, 509):
        for h in (32, 48, 64):
            if groups[(p, h)] != 3:
                raise RuntimeError("Incomplete configuration coverage")

    OUT.parent.mkdir(parents=True, exist_ok=True)

    OUT.write_text(json.dumps({
        "reference_revision": REVISION,
        "parameter_sets": len(keys),
        "records": records
    }, indent=2), encoding="utf-8")

    print("PASS: 18/18 parameter sets")
    print("PASS: 36/36 vector records")
    print("PASS: 252/252 object comparisons")
    print("PASS: fixed-byte boundaries")
    print(f"Created: {OUT}")


if __name__ == "__main__":
    main()
