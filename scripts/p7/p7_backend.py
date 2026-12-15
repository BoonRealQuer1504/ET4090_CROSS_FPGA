"""P7.1B: Python -> P7 Host Tcl adapter (Profile 9, 32-byte message).
Research prototype. No hashing, key storage, or cryptographic mock API.
Run `python scripts/p7/p7_backend.py selftest` without Quartus or a board.
Run `... host-selftest` to exercise the real Tcl selftest without a board.
"""
import argparse
from dataclasses import dataclass, field
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

PROFILE = 9
SK_BYTES, PK_BYTES, ENTROPY_BYTES, MSG_BYTES, SIG_BYTES = 32, 54, 48, 32, 11980
ROOT = Path(__file__).resolve().parents[2]


class BackendError(RuntimeError):
    """Transport, protocol, process or file error; NOT signature rejection."""


@dataclass(frozen=True)
class Metrics:
    profile: int
    input_bytes: int
    output_bytes: int
    cycles: int
    core_ms: float
    host_ms: int


@dataclass(frozen=True)
class KeyPair:
    secret_key: bytes = field(repr=False)
    public_key: bytes
    metrics: Metrics


@dataclass(frozen=True)
class SignResult:
    signature: bytes = field(repr=False)
    metrics: Metrics


@dataclass(frozen=True)
class VerifyResult:
    valid: bool
    metrics: Metrics


# Full line match; never treat MOCK_RESULT or a substring as hardware evidence.
RESULT = re.compile(
    r"RESULT (KEYGEN|SIGN|VERIFY) profile=(\d+) in=(\d+) out=(\d+) "
    r"verified=([01]) cycles=(\d+) core_ms=(\d+\.\d{6}) host_ms=(\d+)"
)


def require_bytes(value, size, label):
    if not isinstance(value, bytes) or len(value) != size:
        raise ValueError(f"{label} must be exactly {size} bytes")
    return value


def parse_result(log, rc, operation, ni, no):
    """Require consistent result, terminal marker, process status and lengths."""
    lines = [line.strip() for line in log.splitlines()]
    if any(line.startswith(("FAIL", "Error:", "MOCK_RESULT")) for line in lines):
        raise BackendError("Tcl reported failure or mock output")
    rows = [line for line in lines if line.startswith("RESULT ")]
    if len(rows) != 1 or not (match := RESULT.fullmatch(rows[0])):
        raise BackendError("Expected exactly one well-formed RESULT row")
    op, pid, inp, out, verified, cycles, core, host = match.groups()
    pid, inp, out, verified, cycles, host = map(int, (pid, inp, out, verified, cycles, host))
    core = float(core)
    if (op, pid, inp, out) != (operation.upper(), PROFILE, ni, no):
        raise BackendError("Operation/profile/byte count mismatch")
    if cycles <= 0 or abs(core - cycles / 50000.0) > 0.000001:
        raise BackendError("Invalid cycle/latency measurement")
    if operation == "verify":
        marker = "PASS P7 VERIFY VALID" if verified else "REJECT P7 VERIFY INVALID"
        expected_rc = 0 if verified else 2
    else:
        if verified:
            raise BackendError("Unexpected verified bit for KeyGen/Sign")
        marker = f"PASS P7 {op} TRANSPORT (not C-reference comparison)"
        expected_rc = 0
    terminals = [line for line in lines if line.startswith(("PASS P7 ", "REJECT P7 "))]
    if terminals != [marker] or rc != expected_rc or lines.index(marker) <= lines.index(rows[0]):
        raise BackendError(f"Inconsistent terminal marker or exit status (rc={rc})")
    return bool(verified), Metrics(pid, inp, out, cycles, core, host)


class Backend:
    """Sequential hardware calls; do not use concurrently with other JTAG clients."""
    def __init__(self, repo=ROOT, quartus_stp="quartus_stp", timeout=180):
        self.repo = Path(repo).resolve()
        self.script = self.repo / "scripts" / "p7" / "p7_host.tcl"
        self.quartus_stp = str(quartus_stp)
        if timeout <= 0:
            raise ValueError("Timeout must be positive")
        self.timeout = timeout

    def _command(self, args):
        if not self.script.is_file():
            raise BackendError("p7_host.tcl missing in repository")
        exe = shutil.which(self.quartus_stp)
        if not exe:
            raise BackendError("quartus_stp not found; configure PATH")
        return [exe, "-t", str(self.script), *map(str, args)]

    def _run(self, args):
        # No shell, no interpolation of user paths, no automatic retry.
        try:
            return subprocess.run(self._command(args), cwd=str(self.repo),
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  encoding="utf-8", errors="replace", timeout=self.timeout,
                                  check=False, shell=False)
        except subprocess.TimeoutExpired as exc:
            raise BackendError("Tcl timed out; inspect JTAG before retrying") from exc
        except OSError as exc:
            raise BackendError(f"Cannot start Tcl or access working directory: {exc}") from exc

    def _transaction(self, op, parts, expected_output):
        # Short-lived binary files; no real keys or entropy in repository/logs.
        # TemporaryDirectory cleanup is not guaranteed secure erasure.
        try:
            with tempfile.TemporaryDirectory(prefix="cross p7 ") as directory:
                base = Path(directory)
                args = [op]
                for name, data in parts:
                    path = base / (name + ".bin")
                    with path.open("xb") as handle:
                        handle.write(data)
                    args.append(str(path))
                output = base / "output.bin"
                if expected_output:
                    args.append(str(output))  # must NOT exist before Tcl writes it
                result = self._run(args)
                valid, metrics = parse_result(result.stdout, result.returncode, op,
                                              sum(len(data) for _, data in parts), expected_output)
                if expected_output:
                    if not output.is_file():
                        raise BackendError("Tcl output file missing")
                    with output.open("rb") as handle:
                        raw = handle.read(expected_output + 1)
                    if len(raw) != expected_output:
                        raise BackendError("Tcl output file has incorrect size")
                else:
                    raw = b""
                return raw, valid, metrics
        except OSError as exc:
            raise BackendError(f"Temporary binary file I/O failed: {exc}") from exc

    def keygen(self, seed):
        require_bytes(seed, SK_BYTES, "seed")
        raw, _, metrics = self._transaction("keygen", [("seed", seed)], SK_BYTES + PK_BYTES)
        return KeyPair(raw[:SK_BYTES], raw[SK_BYTES:], metrics)

    def sign(self, secret_key, entropy, message):
        require_bytes(secret_key, SK_BYTES, "secret key")
        require_bytes(entropy, ENTROPY_BYTES, "entropy")
        require_bytes(message, MSG_BYTES, "message")
        raw, _, metrics = self._transaction("sign", [("sk", secret_key), ("entropy", entropy),
                                                       ("message", message)], SIG_BYTES)
        return SignResult(raw, metrics)

    def verify(self, public_key, message, signature):
        require_bytes(public_key, PK_BYTES, "public key")
        require_bytes(message, MSG_BYTES, "message")
        require_bytes(signature, SIG_BYTES, "signature")
        _, valid, metrics = self._transaction("verify", [("pk", public_key), ("message", message),
                                                         ("signature", signature)], 0)
        return VerifyResult(valid, metrics)

    def host_selftest(self):
        """Run real P7 Tcl mock RPC selftest. Does not access JTAG."""
        result = self._run(["selftest"])
        print(result.stdout, end="" if result.stdout.endswith("\n") else "\n")
        print(f"Tcl exit status: {result.returncode}")
        lines = result.stdout.splitlines()
        if (result.returncode != 0 or any(x.startswith(("FAIL", "Error:")) for x in lines)
                or lines.count("PASS P7 HOST SELFTEST 8/8 (MOCK ONLY)") != 1
                or any(sum(x.startswith(f"PASS T{i:02d} ") for x in lines) != 1 for i in range(1, 9))):
            raise BackendError("Tcl selftest did not satisfy acceptance criteria")
        print("PASS P7 BACKEND TO TCL SELFTEST (MOCK ONLY)")


# Private test fixture. It imitates the CLI protocol in a real child process,
# not CROSS cryptography. It is never used by the normal Backend.
_FIXTURE = r'''
import sys, time
from pathlib import Path
scenario, op, *args = sys.argv[1:]
paths = [Path(p) for p in args]
layouts = {"keygen": [32], "sign": [32,48,32], "verify": [54,32,11980]}
sizes = layouts[op]
assert len(paths) == len(sizes) + (op != "verify")
for path, size in zip(paths, sizes):
    assert path.read_bytes() == bytes(i % 256 for i in range(size))
ni = sum(sizes); no = {"keygen":86,"sign":11980,"verify":0}[op]
if scenario == "timeout": time.sleep(10)
if scenario == "fail": print("FAIL P7: fixture system error"); sys.exit(1)
if no:
    assert not paths[-1].exists()
    if scenario != "missing": paths[-1].write_bytes(bytes(i % 256 for i in range(no + (1 if scenario == "long" else -1 if scenario == "short" else 0))))
v = int(op == "verify" and scenario not in ("reject", "reject_rc0"))
row = f"RESULT {op.upper()} profile={10 if scenario == 'profile' else 9} in={ni} out={no} verified={v} cycles=100 core_ms=0.002000 host_ms=1"
if scenario == "mock": row = "MOCK_" + row
print(row)
if scenario == "duplicate": print(row)
if scenario != "no_marker":
    if op == "verify": print("PASS P7 VERIFY VALID" if v else "REJECT P7 VERIFY INVALID")
    else: print(f"PASS P7 {op.upper()} TRANSPORT (not C-reference comparison)")
if scenario == "contradiction": print("REJECT P7 VERIFY INVALID")
sys.exit(2 if op == "verify" and not v and scenario != "reject_rc0" else 1 if scenario == "bad_rc" else 0)
'''


def selftest():
    class FixtureBackend(Backend):
        def __init__(self, scenario="ok", timeout=10):
            super().__init__(repo=Path.cwd(), timeout=timeout)
            self.scenario = scenario
            self.calls = 0
            self.paths = []

        def _command(self, args):
            self.calls += 1
            self.paths.extend(Path(p) for p in args[1:])
            return [sys.executable, "-c", _FIXTURE, self.scenario, *map(str, args)]

    def data(n):
        return bytes(i % 256 for i in range(n))

    def check(condition):
        if not condition:
            raise AssertionError("Selftest condition failed")

    def rejects(action, kind=BackendError):
        try:
            action()
        except kind:
            return
        raise AssertionError(f"Expected {kind.__name__}")

    def kg(b): return b.keygen(data(32))
    def sg(b): return b.sign(data(32), data(48), data(32))
    def vf(b): return b.verify(data(54), data(32), data(11980))

    tests = []
    def passed(label):
        tests.append(label)
        print(f"PASS T{len(tests):02d} {label}", flush=True)

    b = FixtureBackend(); r = kg(b)
    check(r.secret_key == data(86)[:32] and r.public_key == data(86)[32:])
    passed("KeyGen binary round trip and key split")
    r = sg(b); check(r.signature == data(11980) and r.metrics.cycles == 100)
    passed("Sign binary round trip and metrics")
    check(vf(b).valid is True); passed("Verify accept")
    check(vf(FixtureBackend("reject")).valid is False); passed("Verify reject with exit 2")
    prior = b.calls
    rejects(lambda: b.sign(b"short", data(48), data(32)), ValueError)
    rejects(lambda: b.verify(data(54), "not bytes", data(11980)), ValueError)
    rejects(lambda: b.keygen(data(33)), ValueError)
    check(b.calls == prior); passed("Input type and length guards before subprocess")
    rejects(lambda: vf(FixtureBackend("fail"))); passed("System error distinct from rejection")
    for scenario in ("bad_rc", "reject_rc0", "no_marker", "contradiction"):
        rejects(lambda: vf(FixtureBackend(scenario)))
    passed("Exit code and terminal marker consistency")
    for scenario in ("profile", "duplicate", "mock"):
        rejects(lambda: kg(FixtureBackend(scenario)))
    passed("Profile, duplicate RESULT and mock-marker rejection")
    for scenario in ("missing", "short", "long"):
        f = FixtureBackend(scenario); rejects(lambda: sg(f)); check(all(not p.exists() for p in f.paths))
    passed("Missing, short and oversized output rejected and cleaned")
    f = FixtureBackend("timeout", timeout=0.2)
    rejects(lambda: kg(f)); check(all(not p.exists() for p in f.paths))
    passed("Subprocess timeout and temporary cleanup")
    check(all(not p.exists() for p in b.paths)); passed("Temporary input/output cleanup after success")
    with tempfile.TemporaryDirectory() as d:
        root = Path(d); script = root / "scripts/p7/p7_host.tcl"
        script.parent.mkdir(parents=True); script.touch()
        rejects(lambda: kg(Backend(repo=root, quartus_stp=str(root / "missing_executable"))))
    passed("Missing executable rejected without JTAG")
    print(f"PASS P7 BACKEND SELFTEST {len(tests)}/12 (MOCK CLI ONLY)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("selftest", "host-selftest"))
    parser.add_argument("--repo", type=Path, default=ROOT)
    parser.add_argument("--quartus-stp", default="quartus_stp")
    parser.add_argument("--timeout", type=float, default=180)
    args = parser.parse_args()
    try:
        if args.mode == "selftest":
            selftest()
        else:
            Backend(args.repo, args.quartus_stp, args.timeout).host_selftest()
    except (BackendError, ValueError, AssertionError, OSError) as exc:
        print(f"FAIL P7 BACKEND: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
