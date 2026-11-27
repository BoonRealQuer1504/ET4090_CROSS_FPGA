import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TMP = Path(sys.argv[1]).resolve()

REF = TMP / "Reference_Implementation"
INC = REF / "include"
LIB = REF / "lib"

GCC = shutil.which("gcc")

if not GCC:
    raise RuntimeError("GCC not found")

database = json.loads(
    (TMP / "build/compile_commands.json").read_text()
)

parameters = (INC / "parameters.h").read_text(
    encoding="utf-8", errors="replace"
)

sources = [
    ROOT / "scripts/cross_ref_probe.c",
    LIB / "csprng_hash.c",
    LIB / "fips202.c",
    LIB / "keccakf1600.c",
]

for source in sources:
    if not source.is_file():
        raise FileNotFoundError(source)

configs = {}

for entry in database:
    if Path(entry["file"]).name != "CROSS_benchmark.c":
        continue

    command = entry["command"]

    match = re.search(
        r'CMakeFiles[\\/](CROSS_benchmark_[^/\\\s"]+)\.dir',
        command
    )

    if match is None:
        raise RuntimeError("Cannot identify benchmark target")

    target = match.group(1)

    definitions = re.findall(
        r'(?:^|\s|")-D\s*([A-Za-z_]\w*(?:=[^\s"]+)?)',
        command
    )

    flags = []

    for definition in definitions:
        name = definition.split("=")[0]

        if name == "SHA_3_LIBKECCAK":
            continue

        if re.search(r"\b" + re.escape(name) + r"\b",
                     parameters):
            flags.append("-D" + definition)

    if not flags:
        raise RuntimeError(
            f"Missing parameter definitions: {target}"
        )

    configs[target] = flags

if len(configs) != 18:
    raise RuntimeError(
        f"Expected 18 configurations, found {len(configs)}"
    )

print("PASS: 18 parameter configurations detected", flush=True)

OUT = Path(tempfile.mkdtemp(
    prefix="sampling_direct_", dir=TMP
))

manifest = []

for index, (target, flags) in enumerate(
    sorted(configs.items()), 1
):
    print(f"\n[{index}/18] {target}", flush=True)
    print("Parameters:", " ".join(flags), flush=True)

    objdir = OUT / "obj" / target
    objdir.mkdir(parents=True)

    objects = []

    for source in sources:
        obj = objdir / (source.stem + ".o")

        cmd = [
            GCC, "-std=gnu11", "-O2",
            "-I", str(INC),
            *flags,
            "-c", str(source),
            "-o", str(obj)
        ]

        subprocess.run(cmd, check=True)

        objects.append(str(obj))

        manifest.append({
            "directory": str(ROOT),
            "file": source.as_posix(),
            "arguments": cmd,
            "output": str(obj)
        })

    exe = OUT / (target + ".exe")

    subprocess.run(
        [GCC, *objects, "-lm", "-o", str(exe)],
        check=True
    )

    print(f"PASS: built {exe.name}", flush=True)

(OUT / "compile_commands.json").write_text(
    json.dumps(manifest, indent=2),
    encoding="utf-8"
)

print("\nPASS: 18/18 direct reference builds", flush=True)
print("Reference build directory:", OUT, flush=True)

subprocess.run([
    sys.executable,
    str(ROOT / "scripts/check_cross_reference.py"),
    str(OUT)
], check=True)
