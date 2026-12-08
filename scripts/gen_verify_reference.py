import hashlib
import json
import subprocess
import sys
import tempfile
from pathlib import Path

R = Path(__file__).resolve().parents[1]
REV = "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"


def load(p):
    return json.loads(
        (R / p).read_text(encoding="utf-8")
    )


def need(ok, explanation):
    if not ok:
        raise RuntimeError(explanation)


def run(cmd, data=None):
    p = subprocess.run(
        list(map(str, cmd)),
        input=data,
        text=True,
        capture_output=True,
        timeout=300
    )

    if p.returncode:
        raise RuntimeError(
            f"{cmd}\n{p.stdout}\n{p.stderr}"
        )

    return p.stdout.strip()


def fixed_weight(shake, digest, t, w, budget):
    raw = shake(
        digest + (3*t).to_bytes(2, "little")
    ).digest(budget)

    bits = int.from_bytes(raw, "little")
    remaining = budget * 8

    mask = [1]*w + [0]*(t-w)

    for i in range(t-1):
        width = (t-i-1).bit_length()

        while True:
            need(
                remaining >= width,
                "Challenge 2 budget exhausted"
            )

            v = bits & ((1 << width)-1)
            bits >>= width
            remaining -= width

            if v < t-i:
                break

        mask[i], mask[i+v] = mask[i+v], mask[i]

    return bytes(mask)


def collect():
    prof = load(
        "tb/tree/vectors/seed_tree_reference.json"
    )

    pack = load(
        "results/verification/sign_pack_summary.json"
    )

    ch = load(
        "results/verification/sign_chall2_summary.json"
    )

    for d in (prof, pack, ch):
        need(
            d["reference_revision"] == REV,
            "Wrong reference revision"
        )

    need(
        len(prof["profiles"]) == 18
        and len(pack["jobs"]) == 36
        and len(ch["jobs"]) == 36,
        "Wrong corpus size"
    )

    data = []

    with (
        R / "tb/system/vectors/sign_chall2.txt"
    ).open() as f:

        need(
            int(f.readline()) == 36,
            "Wrong challenge vector count"
        )

        for cid in range(36):

            pid, ci, t, n, b, w, pb = map(
                int, f.readline().split()
            )

            need(
                cid == 2*pid + ci,
                "Wrong challenge case order"
            )

            d1, d2, c2 = [
                bytes.fromhex(f.readline())
                for _ in range(3)
            ]

            alpha = []

            for _ in range(t):
                alpha.append(int(f.readline(), 16))

                for _ in range(n+1):
                    need(
                        bool(f.readline()),
                        "Truncated challenge vector"
                    )

            p = pack["jobs"][cid]
            q = ch["jobs"][cid]

            need(
                (pid, ci, t, b, w, pb)
                == tuple(
                    p[k] for k in
                    ("profile", "case", "t", "b", "w", "pb")
                ),
                "Packing metadata mismatch"
            )

            need(
                (pid, ci, t, b, w)
                == tuple(
                    q[k] for k in
                    ("profile", "case", "rounds", "b", "w")
                ),
                "Challenge metadata mismatch"
            )

            d = load(
                f"results/verification/sign_reference/"
                f"profile_{pid:02d}/case_{ci}.json"
            )

            pk, msg, sig = [
                bytes.fromhex(d[k])
                for k in ("pk", "message", "signature")
            ]

            need(
                len(msg) == d["message_length"]
                and len(msg) > 0,
                "Invalid fixture message"
            )

            need(
                len(sig) == p["outputs"],
                "Incorrect signature length"
            )

            shake = (
                hashlib.shake_128
                if b == 32
                else hashlib.shake_256
            )

            H = lambda x: shake(
                x + b"\x00\x80"
            ).digest(b)

            need(
                H(H(msg) + sig[b:2*b] + sig[:b]) == d1,
                "Challenge 1 digest mismatch"
            )

            need(
                sig[2*b:3*b] == d2,
                "Challenge 2 digest mismatch"
            )

            pg = (
                prof["profiles"][pid]["family"]
                == "RSDPG"
            )

            prime, width = (
                (509, 9) if pg else (127, 7)
            )

            raw = shake(
                d1 + (3*t-1).to_bytes(2, "little")
            ).digest(4*t)

            bits = int.from_bytes(raw, "little")
            aa = []

            for _ in range(len(raw)*8//width):
                x = (bits & ((1 << width)-1)) + 1
                bits >>= width

                if x < prime:
                    aa.append(x)

                if len(aa) == t:
                    break

            need(
                aa == alpha,
                "Challenge 1 sampling mismatch"
            )

            need(
                fixed_weight(
                    shake, d2, t, w, q["budget"]
                ) == c2,
                "Challenge 2 mask mismatch"
            )

            # Signature field offsets:
            # salt | digest_cmt | digest_chall2
            # path | proof | resp_1 | resp_0

            a = 3*b
            z = a + p["path"]
            r = z + p["proof"]
            y = r + (t-w)*b
            v = y + pb

            need(
                y + (t-w)*(pb+p["vp"]) == len(sig),
                "Signature layout mismatch"
            )

            # Alter one coefficient while keeping it
            # inside the corresponding finite field.

            def safe_xor(off, width, mod):
                val = (
                    int.from_bytes(
                        sig[off:off+2], "little"
                    ) & ((1 << width)-1)
                )

                need(
                    val < mod,
                    "Noncanonical positive fixture"
                )

                return next(
                    1 << k
                    for k in range(min(width, 8))
                    if (val ^ (1 << k)) < mod
                )

            # target:
            # 0 = unchanged
            # 1 = public key
            # 2 = message
            # 3 = signature

            tests = [
                ("valid", 0, 0, 0, 1),
                ("message", 2, 0, 1, 0),
                ("public_key_seed", 1, 0, 1, 0),
                ("salt", 3, 0, 1, 0),
                ("digest_cmt", 3, b, 1, 0),
                ("digest_chall2", 3, 2*b, 1, 0),
                ("seed_path", 3, a, 1, 0),
                ("merkle_proof", 3, z, 1, 0),
                ("response_commitment", 3, r, 1, 0),
                (
                    "response_y", 3, y,
                    safe_xor(
                        y,
                        9 if pg else 7,
                        509 if pg else 127
                    ), 0
                ),
                (
                    "response_v", 3, v,
                    safe_xor(
                        v,
                        7 if pg else 3,
                        127 if pg else 7
                    ), 0
                ),
            ]

            data.append(
                (
                    pid, ci, pk, msg, sig,
                    d1, d2, c2, alpha, tests
                )
            )

        need(
            not f.read().strip(),
            "Extra challenge data"
        )

    # Cross-check against the previously validated
    # Full Sign signature corpus.

    with (
        R / "tb/system/vectors/sign_full.txt"
    ).open() as f:

        words = (
            x for line in f for x in line.split()
        )

        need(
            int(next(words)) == 36,
            "Wrong Full Sign vector count"
        )

        for pid, ci, pk, msg, sig, *_ in data:

            p, c, ml, ni, ns = [
                int(next(words)) for _ in range(5)
            ]

            need(
                (p, c, ml, ns)
                == (pid, ci, len(msg), len(sig)),
                "Full Sign header mismatch"
            )

            for _ in range(ni):
                next(words)

            expected = bytes(
                int(next(words), 16)
                for _ in range(ns)
            )

            need(
                expected == sig,
                "Full Sign signature mismatch"
            )

        need(
            next(words, None) is None,
            "Extra Full Sign vector data"
        )

    return prof["profiles"], data


C = r'''
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include "CROSS.h"

void randombytes(
    unsigned char *x,
    unsigned long long n
) {
    (void)x;
    (void)n;
    abort();
}

static void gethex(void *ptr, size_t n) {
    unsigned char *p = ptr;

    for (size_t i = 0; i < n; i++) {
        unsigned x;

        if (scanf("%2x", &x) != 1)
            exit(2);

        p[i] = (unsigned char)x;
    }
}

int main(void) {
    unsigned a, b, c;

    pk_t pk;
    CROSS_sig_t *sig = malloc(sizeof(*sig));

    if (!sig || scanf("%u %u %u", &a, &b, &c) != 3)
        return 2;

    if (a != sizeof(pk) ||
        c != sizeof(*sig) ||
        b > 65533)
        return 3;

    char *msg = malloc(b ? b : 1);

    if (!msg)
        return 4;

    gethex(&pk, a);
    gethex(msg, b);
    gethex(sig, c);

    int valid = CROSS_verify(
        &pk, msg, (uint64_t)b, sig
    );

    printf("%d\n", valid);

    free(msg);
    free(sig);

    return 0;
}
'''


def main():
    ref = Path(sys.argv[1]).resolve()

    need(
        run([
            "git", "-C", ref, "rev-parse", "HEAD"
        ]) == REV,
        "Wrong C reference HEAD"
    )

    need(
        not run([
            "git", "-C", ref,
            "status", "--porcelain",
            "--untracked-files=no",
            "--", "Reference_Implementation"
        ]),
        "Modified reference implementation"
    )

    base = ref / "Reference_Implementation"

    profiles, data = collect()

    print(
        "PASS: 36 signature layouts and "
        "independent Challenge 1/2 checks",
        flush=True
    )

    jobs = []
    lines = ["36"]

    with tempfile.TemporaryDirectory() as tmp:

        td = Path(tmp)

        probe = td / "verify_probe.c"
        probe.write_text(C, encoding="utf-8")

        for pid, p in enumerate(profiles):

            exe = td / f"verify_{pid}.exe"

            cmd = [
                "gcc",
                "-std=c11",
                "-O2",
                "-DSKIP_ASSERT=1",
                f'-D{p["family"]}=1',
                f'-DCATEGORY_{p["category"]}=1',
                f'-D{p["mode"]}=1',
                "-I", base / "include",
                "-I", base / "lib",
                probe
            ]

            if p["mode"] == "SPEED":
                cmd += ["-DNO_TREES=1"]

            cmd += [
                base / "lib" / s
                for s in (
                    "CROSS.c",
                    "csprng_hash.c",
                    "pack_unpack.c",
                    "fips202.c",
                    "keccakf1600.c",
                    "seedtree.c",
                    "merkle.c"
                )
            ]

            run(cmd + ["-o", exe])

            for (
                _, ci, pk, msg, sig,
                d1, d2, c2, alpha, tests
            ) in data[2*pid:2*pid+2]:

                streams = (pk, msg, sig)
                results = []

                for (
                    name, target, off, xor, expected
                ) in tests:

                    buf = [
                        bytearray(s) for s in streams
                    ]

                    if target:
                        buf[target-1][off] ^= xor

                    inp = (
                        f"{len(pk)} {len(msg)} {len(sig)}\n"
                        + b"".join(buf).hex()
                        + "\n"
                    )

                    try:
                        actual = int(run([exe], inp))
                    except Exception as e:
                        raise RuntimeError(
                            f"profile={pid} case={ci} "
                            f"test={name}: C probe failed"
                        ) from e

                    need(
                        actual == expected,
                        f"FAIL profile={pid} case={ci} "
                        f"test={name} expected={expected} "
                        f"actual={actual}"
                    )

                    results.append(
                        dict(
                            name=name,
                            target=target,
                            offset=off,
                            xor=xor,
                            expected=actual
                        )
                    )

                lines.append(
                    f"{pid} {ci} {len(pk)} "
                    f"{len(msg)} {len(sig)} {len(tests)}"
                )

                for seq in streams:

                    for i in range(0, len(seq), 64):

                        lines.append(
                            " ".join(
                                f"{x:02x}"
                                for x in seq[i:i+64]
                            )
                        )

                lines.extend(
                    f"{r['target']} "
                    f"{r['offset']} "
                    f"{r['xor']} "
                    f"{r['expected']}"
                    for r in results
                )

                jobs.append(
                    dict(
                        profile=pid,
                        case=ci,
                        pk_bytes=len(pk),
                        message_bytes=len(msg),
                        signature_bytes=len(sig),
                        digest_chall1=d1.hex(),
                        digest_chall2=d2.hex(),
                        challenge1=alpha,
                        challenge2=c2.hex(),
                        tests=results
                    )
                )

                print(
                    f"PASS profile={pid:02d} case={ci} "
                    f"accepted=1 rejected={len(tests)-1}",
                    flush=True
                )

    meta = dict(
        reference_revision=REV,
        profiles=18,
        base_cases=36,
        positive=36,
        negative=sum(
            len(j["tests"])-1 for j in jobs
        ),
        jobs=jobs
    )

    meta["tests_total"] = (
        meta["positive"] + meta["negative"]
    )

    meta["signature_bytes"] = sum(
        j["signature_bytes"] for j in jobs
    )

    meta["rounds"] = sum(
        len(j["challenge1"]) for j in jobs
    )

    (
        R / "tb/system/vectors/verify_reference.txt"
    ).write_text(
        "\n".join(lines) + "\n",
        encoding="ascii"
    )

    (
        R / "results/verification/"
        "verify_reference_summary.json"
    ).write_text(
        json.dumps(meta, indent=2) + "\n",
        encoding="utf-8"
    )

    report = [
        "# P5.5.1 CROSS Verify C reference",
        "",
        "Status: PASS",
        f"C reference revision: {REV}",
        f"Profiles: {meta['profiles']}",
        f"Positive cases accepted: {meta['positive']}",
        f"Negative cases rejected: {meta['negative']}",
        f"Total transactions: {meta['tests_total']}",
        f"Challenge rounds cross-checked: {meta['rounds']}",
        f"Base signature bytes: {meta['signature_bytes']}",
        "",
        "CROSS_verify compiled with SKIP_ASSERT=1.",
        "No RTL/board evaluation.",
        "",
        "| Profile | Case | PK bytes | Message bytes | Signature bytes | Accepted | Rejected |",
        "|---:|---:|---:|---:|---:|---:|---:|"
    ]

    for j in jobs:

        report.append(
            f"| {j['profile']} | {j['case']} | "
            f"{j['pk_bytes']} | {j['message_bytes']} | "
            f"{j['signature_bytes']} | "
            f"1 | {len(j['tests'])-1} |"
        )

    (
        R / "results/verification/"
        "verify_reference_validation.md"
    ).write_text(
        "\n".join(report) + "\n",
        encoding="utf-8"
    )

    print(
        f"PASS: {meta['positive']} valid + "
        f"{meta['negative']} altered transactions",
        flush=True
    )

    print(
        "PASS: P5.5.1 C Verify reference corpus generated",
        flush=True
    )


if __name__ == "__main__":
    main()
