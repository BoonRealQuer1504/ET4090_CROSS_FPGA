from pathlib import Path
import hashlib
import itertools
import json
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]

EXPECTED_REVISION = (
    "7e9a4d93ab072b7c59f89589d0eb2d90751330fb"
)

OUT = ROOT / "results/verification/sign_reference"
BUILD = ROOT / "build/p541_sign"

RNG_CAPACITY = 4096


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def run(args, **kwargs):
    result = subprocess.run(
        [str(x) for x in args],
        cwd=ROOT,
        text=True,
        capture_output=True,
        **kwargs
    )

    if result.returncode != 0:
        raise RuntimeError(
            "Command failed:\n"
            + " ".join(map(str, args))
            + "\n"
            + result.stdout
            + "\n"
            + result.stderr
        )

    return result.stdout


def strip_comments(text):
    return re.sub(
        r"/\*.*?\*/|//[^\n]*",
        "",
        text,
        flags=re.S
    )


def locate_source(ref, filename):
    direct = ref / "lib" / filename

    if direct.is_file():
        return direct

    matches = sorted(ref.rglob(filename))

    require(
        len(matches) == 1,
        f"Cannot uniquely locate {filename}: {matches}"
    )

    return matches[0]


def deterministic_bytes(label, length):
    return hashlib.shake_256(
        label.encode("ascii")
    ).digest(length)


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def signature_members(header):
    text = strip_comments(
        header.read_text(encoding="utf-8")
    )

    for match in re.finditer(
        r"\btypedef\s+struct\b[^{};]*\{",
        text
    ):
        start = match.end()
        depth = 1
        end = start

        while end < len(text) and depth:
            if text[end] == "{":
                depth += 1
            elif text[end] == "}":
                depth -= 1

            end += 1

        if depth != 0:
            continue

        trailer = text[end:text.find(";", end)]

        if not re.search(
            r"\bCROSS_sig_t\b",
            trailer
        ):
            continue

        body = text[start:end - 1]

        body = re.sub(
            r"^\s*#[^\n]*",
            "",
            body,
            flags=re.M
        )

        members = []
        declaration = ""
        nested = 0

        for char in body:
            if char == "{":
                nested += 1
            elif char == "}":
                nested -= 1

            if char == ";" and nested == 0:
                item = declaration.strip()
                declaration = ""

                if not item:
                    continue

                field = re.search(
                    r"([A-Za-z_]\w*)\s*"
                    r"(?:\[[^\]]*\]\s*)*$",
                    item
                )

                require(
                    field is not None,
                    f"Unsupported struct member: {item}"
                )

                members.append(field.group(1))

            else:
                declaration += char

        require(
            len(members) > 0,
            "Empty CROSS_sig_t"
        )

        require(
            "salt" in members,
            "Signature salt field not found"
        )

        return members

    raise RuntimeError(
        "CROSS_sig_t declaration not found"
    )


# P5.4.1: unique signature fields
_p541_signature_members = signature_members

def signature_members(*args, **kwargs):

    fields = list(dict.fromkeys(
        _p541_signature_members(*args, **kwargs)
    ))

    expected = [
        "salt",
        "digest_cmt",
        "digest_chall_2",
        "path",
        "proof",
        "resp_1",
        "resp_0"
    ]

    if fields != expected:
        raise RuntimeError(
            f"Unexpected CROSS signature fields: {fields}"
        )

    return fields



def create_source_map(ref, members):
    source = locate_source(ref, "CROSS.c")
    lines = source.read_text(
        encoding="utf-8"
    ).splitlines()

    markers = re.compile(
        r"CROSS_sign|CROSS_verify|randombytes|"
        r"seed|salt|csprng|commit|cmt|"
        r"chall|merkle|proof|path|pack|rsp|"
        r"response|syndrome|digest",
        flags=re.I
    )

    inside_sign = False
    selected = []

    for number, line in enumerate(lines, 1):
        if re.search(r"\bCROSS_sign\s*\(", line):
            inside_sign = True

        if re.search(r"\bCROSS_verify\s*\(", line):
            if inside_sign:
                break

        if inside_sign and markers.search(line):
            selected.append(
                f"{number:5d}: {line}"
            )

    require(
        selected,
        "CROSS_sign source map is empty"
    )

    content = [
        f"Reference revision: {EXPECTED_REVISION}",
        "",
        "Signature structure members:",
        *members,
        "",
        "CROSS_sign relevant source lines:",
        *selected
    ]

    (OUT / "source_map.txt").write_text(
        "\n".join(content) + "\n",
        encoding="utf-8"
    )


def compile_probe(
    gcc,
    ref,
    profile_id,
    family,
    category,
    mode
):
    exe = BUILD / f"sign_profile_{profile_id:02d}.exe"

    sources = [
        "CROSS.c",
        "sign.c",
        "csprng_hash.c",
        "pack_unpack.c",
        "fips202.c",
        "keccakf1600.c",
        "seedtree.c",
        "merkle.c"
    ]

    flags = [
        "-std=c11", "-DSKIP_ASSERT=1",
        "-O2",
        f"-D{family}=1",
        f"-DCATEGORY_{category}=1",
        f"-D{mode}=1",
        "-I", ref / "include",
        "-I", BUILD
    ]

    if mode == "SPEED":
        flags.append("-DNO_TREES=1")

    target = run([gcc, "-dumpmachine"]).strip()

    if "mingw" in target.lower():
        flags.append("-Wl,--stack,33554432")

    command = [
        gcc,
        *flags,
        ROOT / "scripts/cross_sign_probe.c",
        *[
            locate_source(ref, filename)
            for filename in sources
        ],
        "-o",
        exe
    ]

    run(command)

    require(
        exe.is_file(),
        f"Executable not created: {exe}"
    )

    return exe


def parse_probe_output(stdout):
    values = {}

    for line in stdout.splitlines():
        if "=" not in line:
            continue

        key, value = line.split("=", 1)
        key = key.strip()

        require(
            key not in values,
            f"Duplicate output key: {key}"
        )

        values[key] = value.strip()

    require(
        values.get("result") == "PASS",
        "C-reference probe did not report PASS"
    )

    return values


def make_case(exe, profile_id, case_id):
    label = (
        f"CROSS-P541-P{profile_id:02d}-C{case_id}"
    )

    key_rng = deterministic_bytes(
        label + "-KEYGEN", RNG_CAPACITY
    )

    sign_rng = deterministic_bytes(
        label + "-SIGN", RNG_CAPACITY
    )

    message = deterministic_bytes(
        label + "-MESSAGE",
        32 if case_id == 0 else 137
    )

    stdin = "\n".join([
        str(len(message)),
        key_rng.hex(),
        sign_rng.hex(),
        message.hex(),
        ""
    ])

    first = parse_probe_output(
        run([exe], input=stdin, timeout=300)
    )

    second = parse_probe_output(
        run([exe], input=stdin, timeout=300)
    )

    require(
        first == second,
        "Deterministic replay mismatch"
    )

    require(
        first["verify_valid"] == "1",
        "Valid signature verification failed"
    )

    require(
        first["verify_modified"] == "0",
        "Modified message verification failed"
    )

    signature = bytes.fromhex(
        first["signature"]
    )

    sk = bytes.fromhex(first["sk"])
    pk = bytes.fromhex(first["pk"])

    require(
        len(signature) == int(first["sig_bytes"]),
        "Signature size mismatch"
    )

    require(
        len(sk) == int(first["sk_bytes"]),
        "Secret key size mismatch"
    )

    require(
        len(pk) == int(first["pk_bytes"]),
        "Public key size mismatch"
    )

    layout = {}
    fields = {}

    for key, value in first.items():
        if not key.startswith("layout."):
            continue

        name = key[len("layout."):]

        offset, size = map(
            int, value.split(",")
        )

        field_data = bytes.fromhex(
            first["field." + name]
        )

        require(
            offset + size <= len(signature),
            f"Field outside signature: {name}"
        )

        require(
            len(field_data) == size,
            f"Field size mismatch: {name}"
        )

        require(
            signature[offset:offset + size]
            == field_data,
            f"Field data mismatch: {name}"
        )

        layout[name] = {
            "offset": offset,
            "size": size
        }

        fields[name] = field_data.hex()

    rng_trace = {}

    for phase, source in [
        ("keygen", key_rng),
        ("sign", sign_rng)
    ]:
        trace = []
        cursor = 0

        count = int(
            first[f"{phase}_rng_calls"]
        )

        for index in range(count):
            offset, size = map(
                int,
                first[
                    f"rng.{phase}.{index}"
                ].split(",")
            )

            require(
                offset == cursor,
                "RNG offset mismatch"
            )

            require(
                offset + size <= len(source),
                "RNG range mismatch"
            )

            trace.append({
                "index": index,
                "offset": offset,
                "length": size,
                "data": source[
                    offset:offset + size
                ].hex()
            })

            cursor += size

        require(
            cursor == int(
                first[f"{phase}_rng_used"]
            ),
            "RNG total length mismatch"
        )

        rng_trace[phase] = trace

    return {
        "profile": profile_id,
        "case": case_id,
        "message_length": len(message),
        "message": message.hex(),
        "sk": sk.hex(),
        "pk": pk.hex(),
        "signature": signature.hex(),
        "sk_bytes": len(sk),
        "pk_bytes": len(pk),
        "signature_bytes": len(signature),
        "signature_sha256": sha256(signature),
        "rng_trace": rng_trace,
        "signature_layout": layout,
        "signature_fields": fields,
        "valid_signature_verified": True,
        "modified_message_rejected": True,
        "deterministic_replay": True
    }


def main():
    require(
        len(sys.argv) == 2,
        "Usage: python scripts/gen_sign_reference.py "
        "C:/FPGA/CROSS-reference"
    )

    reference_root = Path(
        sys.argv[1]
    ).resolve()

    ref = (
        reference_root
        / "Reference_Implementation"
    )

    revision = run([
        "git",
        "-C", reference_root,
        "rev-parse", "HEAD"
    ]).strip()

    require(
        revision == EXPECTED_REVISION,
        f"Unexpected reference revision: {revision}"
    )

    status = run([
        "git",
        "-C", reference_root,
        "status", "--porcelain"
    ])

    require(
        not status.strip(),
        "C-reference working tree is not clean"
    )

    gcc = shutil.which("gcc")

    require(
        gcc is not None,
        "GCC not found in PATH"
    )

    OUT.mkdir(parents=True, exist_ok=True)
    BUILD.mkdir(parents=True, exist_ok=True)

    members = signature_members(
        ref / "include/CROSS.h"
    )

    print(
        "Signature fields:",
        ", ".join(members)
    )

    (BUILD / "sign_fields.inc").write_text(
        "".join(
            f"FIELD({name});\n"
            for name in members
        ),
        encoding="utf-8"
    )

    create_source_map(ref, members)

    profiles = list(
        itertools.product(
            ["RSDP", "RSDPG"],
            [1, 3, 5],
            ["SPEED", "BALANCED", "SIG_SIZE"]
        )
    )

    expected_sizes = {
        ("RSDP", 1): (32, 77),
        ("RSDP", 3): (48, 115),
        ("RSDP", 5): (64, 153),
        ("RSDPG", 1): (32, 54),
        ("RSDPG", 3): (48, 83),
        ("RSDPG", 5): (64, 106)
    }

    manifest = {
        "reference_revision": revision,
        "profiles": [],
        "test_cases": 0,
        "signature_bytes": 0,
        "status": "IN_PROGRESS"
    }

    for profile_id, (
        family, category, mode
    ) in enumerate(profiles):

        exe = compile_probe(
            gcc,
            ref,
            profile_id,
            family,
            category,
            mode
        )

        folder = OUT / f"profile_{profile_id:02d}"
        folder.mkdir(
            parents=True,
            exist_ok=True
        )

        entry = {
            "profile": profile_id,
            "family": family,
            "category": category,
            "mode": mode,
            "cases": []
        }

        for case_id in range(2):
            case = make_case(
                exe,
                profile_id,
                case_id
            )

            require(
                (
                    case["sk_bytes"],
                    case["pk_bytes"]
                ) == expected_sizes[
                    (family, category)
                ],
                "Key size differs from P5.3"
            )

            path = folder / f"case_{case_id}.json"

            path.write_text(
                json.dumps(
                    case,
                    indent=2
                ) + "\n",
                encoding="utf-8"
            )

            entry["cases"].append({
                "file": str(
                    path.relative_to(OUT)
                ),
                "message_bytes": case["message_length"],
                "signature_bytes": case["signature_bytes"],
                "signature_sha256": case["signature_sha256"],
                "rng_keygen_calls": len(
                    case["rng_trace"]["keygen"]
                ),
                "rng_sign_calls": len(
                    case["rng_trace"]["sign"]
                )
            })

            manifest["test_cases"] += 1

            manifest["signature_bytes"] += (
                case["signature_bytes"]
            )

            print(
                f"PASS profile={profile_id:02d} "
                f"case={case_id} "
                f"{family} CAT{category} {mode} "
                f"SK={case['sk_bytes']} "
                f"PK={case['pk_bytes']} "
                f"MSG={case['message_length']} "
                f"SIG={case['signature_bytes']} "
                f"RNG_SIGN="
                f"{len(case['rng_trace']['sign'])}",
                flush=True
            )

        manifest["profiles"].append(entry)

    require(
        len(manifest["profiles"]) == 18,
        "Profile count mismatch"
    )

    require(
        manifest["test_cases"] == 36,
        "Test count mismatch"
    )

    manifest["status"] = "PASS"

    (OUT / "manifest.json").write_text(
        json.dumps(
            manifest,
            indent=2
        ) + "\n",
        encoding="utf-8"
    )

    print("PASS: 18/18 CROSS parameter sets")
    print("PASS: 36 C-reference signatures")
    print("PASS: 36 deterministic replays")
    print("PASS: 36 valid-message verifications")
    print("PASS: 36 modified-message rejections")
    print("PASS: RNG traces and signature layouts")
    print(
        "Total signature bytes:",
        manifest["signature_bytes"]
    )

    print("PASS: P5.4.1 Sign reference regression")


if __name__ == "__main__":
    main()
