"""P7.5A: application-level mutation laboratory, NOT physical fault injection.
Mock is the default, publicly forgeable and NOT CROSS. Hardware is opt-in.
Only use dummy data and a trusted, stable local file. No input file is modified.
No persistent keys/signatures; hardware backend uses its usual temporary files.
"""
import argparse
from dataclasses import dataclass
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

from p7_backend import Backend, BackendError, Metrics, VerifyResult, MSG_BYTES
from p7_keys import generate_keypair, sign_message
from p7_message import PreparedMessage, prepare_bytes, prepare_file
from p7_mock import MockBackend
from p7_signature import (HEADER_BYTES, CONTAINER_BYTES, make_envelope,
                          encode, decode, verify_prepared,
                          PublicKeyMismatch, SignatureFormatError)

MAX_INPUT_BYTES = 8 * 1024 * 1024  # laboratory snapshot limit, not P7 hashing limit
CASE_COUNT = 17


@dataclass(frozen=True)
class FaultResult:
    case_id: str
    label: str
    expected: str
    actual: str
    layer: str
    metrics: object = None

    @property
    def passed(self):
        return self.expected == self.actual


def flip(data, offset):
    if not isinstance(data, bytes) or type(offset) is not int or not 0 <= offset < len(data):
        raise ValueError("Invalid byte or offset")
    return data[:offset] + bytes([data[offset] ^ 1]) + data[offset + 1:]


def validate_data(data):
    if not isinstance(data, bytes) or not 1 <= len(data) <= MAX_INPUT_BYTES:
        raise ValueError("Laboratory needs 1 to 8388608 input bytes")
    return data


def read_sample(path):
    """Read a bounded snapshot without editing source; cross-check stable file digest."""
    path = Path(path).expanduser()
    if not path.is_file() or path.stat().st_size > MAX_INPUT_BYTES:
        raise ValueError("Choose an existing regular file of at most 8 MiB")
    with path.open("rb") as handle:
        data = validate_data(handle.read(MAX_INPUT_BYTES + 1))
    if prepare_bytes(data) != prepare_file(path):
        raise RuntimeError("Input changed during sample preparation")
    return data


class VerifyProbe:
    """Count calls so preflight rejection is distinguishable from backend rejection."""
    def __init__(self, backend):
        self.backend = backend
        self.calls = 0

    def verify(self, pk, message, signature):
        self.calls += 1
        return self.backend.verify(pk, message, signature)


def evaluate(probe, case_id, label, expected, action):
    before = probe.calls
    metrics = None
    try:
        result = action()
        if (not isinstance(result, VerifyResult) or type(result.valid) is not bool
                or not isinstance(result.metrics, Metrics)):
            raise BackendError("Invalid verification result")
        actual = "VALID" if result.valid else "INVALID"
        metrics = result.metrics
    except PublicKeyMismatch:
        actual = "KEY_MISMATCH"
    except SignatureFormatError:
        actual = "FORMAT_REJECTED"
    except BackendError:
        actual = "SYSTEM_ERROR"
    except Exception:
        actual = "UNEXPECTED_ERROR"
    count = probe.calls - before
    layer = ("BACKEND" if count else
             "PREFLIGHT" if actual in ("KEY_MISMATCH", "FORMAT_REJECTED")
             else "NO_VERIFY")
    # A matching status at the wrong layer must not pass.
    wanted_calls = 0 if expected in ("KEY_MISMATCH", "FORMAT_REJECTED") else 1
    if count != wanted_calls and actual == expected:
        actual = "UNEXPECTED_CALL_PATH"
    return FaultResult(case_id, label, expected, actual, layer, metrics)


def run_suite(backend, data, *, mode="mock", emit=None):
    """Use fresh ephemeral keys. Stop on unexpected results (including transport errors)."""
    validate_data(data)
    if mode not in ("mock", "hardware"):
        raise ValueError("Unsupported mode")
    if (mode == "mock") != isinstance(backend, MockBackend):
        raise ValueError("Backend and mode mismatch")
    if mode == "hardware" and not isinstance(backend, Backend):
        raise ValueError("Hardware mode requires Backend")
    original = prepare_bytes(data)
    pair = generate_keypair(backend)
    other = generate_keypair(backend)
    if pair.public_key == other.public_key:
        raise BackendError("Fresh test keys unexpectedly identical")
    pk = pair.public_key
    signature = sign_message(backend, pair.secret_key, original.message).signature
    envelope = make_envelope(pk, signature, mode=mode)
    raw = encode(envelope)
    probe = VerifyProbe(backend)
    changed = flip(data, len(data) // 2)

    def verify(prepared=original, container=envelope, public_key=pk):
        return verify_prepared(probe, public_key, prepared, container, mode=mode)

    def verify_raw(container_bytes):
        return verify(container=decode(container_bytes, mode=mode))

    def verify_data(content):
        return verify(prepare_bytes(content))

    def resigned():
        prepared = prepare_bytes(changed)
        signed = sign_message(backend, pair.secret_key, prepared.message)
        return verify(prepared, make_envelope(pk, signed.signature, mode=mode))

    mid = len(data) // 2
    cases = (
        ("F01", "original data", "VALID", verify),
        ("F02", "same signature replay (control)", "VALID", verify),
        ("F03", "content bit flip", "INVALID", lambda: verify_data(changed)),
        ("F04", "content byte deletion", "INVALID", lambda: verify_data(data[:mid] + data[mid+1:])),
        ("F05", "content byte insertion", "INVALID", lambda: verify_data(data[:mid] + b"\x00" + data[mid:])),
        ("F06", "content byte duplication", "INVALID", lambda: verify_data(data[:mid] + data[mid:mid+1] + data[mid:])),
        ("F07", "digest bit flip", "INVALID", lambda: verify(PreparedMessage(flip(original.message, MSG_BYTES-1), original.byte_count))),
        ("F08", "signature first byte flip", "INVALID", lambda: verify_raw(flip(raw, HEADER_BYTES))),
        ("F09", "signature middle byte flip", "INVALID", lambda: verify_raw(flip(raw, HEADER_BYTES + len(signature)//2))),
        ("F10", "signature last byte flip", "INVALID", lambda: verify_raw(flip(raw, len(raw)-1))),
        ("F11", "wrong public key fingerprint", "KEY_MISMATCH", lambda: verify(public_key=other.public_key)),
        ("F12", "wrong valid key with matching header", "INVALID", lambda: verify(container=make_envelope(other.public_key, signature, mode=mode), public_key=other.public_key)),
        ("F13", "truncated signature container", "FORMAT_REJECTED", lambda: verify_raw(raw[:-1])),
        ("F14", "extra container byte", "FORMAT_REJECTED", lambda: verify_raw(raw + b"\x00")),
        ("F15", "unsupported header version", "FORMAT_REJECTED", lambda: verify_raw(flip(raw, 8))),
        ("F16", "opposite mode container", "FORMAT_REJECTED", lambda: verify_raw(encode(make_envelope(pk, signature, mode="hardware" if mode == "mock" else "mock")))),
        ("F17", "changed data signed again (control)", "VALID", resigned),
    )
    results = []
    for case_id, label, expected, action in cases:
        row = evaluate(probe, case_id, label, expected, action)
        results.append(row)
        if emit is not None:
            emit(row)
        if not row.passed:
            break  # no automatic retry/fallback after mismatch or transport failure
    return results


def suite_passed(rows):
    return (len(rows) == CASE_COUNT and
            [r.case_id for r in rows] == [f"F{i:02d}" for i in range(1, CASE_COUNT+1)]
            and all(r.passed for r in rows))


def print_row(row, mode):
    timing = "fpga_cycles=N/A fpga_core_ms=N/A host_transport_ms=N/A"
    if mode == "hardware" and row.metrics is not None:
        m = row.metrics
        timing = f"fpga_cycles={m.cycles} fpga_core_ms={m.core_ms:.6f} host_transport_ms={m.host_ms}"
    print(f"{'PASS' if row.passed else 'FAIL'} {row.case_id} {row.label} | "
          f"expected={row.expected} actual={row.actual} layer={row.layer} | {timing}", flush=True)


def check(value):
    if not value:
        raise AssertionError("Fault laboratory self-test failed")


def rejects(kind, action):
    try:
        action()
    except kind:
        return
    raise AssertionError(f"Expected {kind.__name__}")


def selftest():
    backend = MockBackend()
    data = b"Hello FPGA\x00\xff"
    rows = run_suite(backend, data)
    check(suite_passed(rows))
    print("PASS T01 all 17 mock fault/control cases")
    check(sum(r.layer == "PREFLIGHT" for r in rows) == 5 and
          sum(r.layer == "BACKEND" for r in rows) == 12 and
          all(r.metrics is None for r in rows if r.layer == "PREFLIGHT"))
    print("PASS T02 preflight and backend call separation")
    check([r.case_id for r in rows if r.actual == "VALID"] == ["F01", "F02", "F17"])
    print("PASS T03 replay and authorized re-sign controls accepted")
    check(suite_passed(run_suite(backend, b"\x00")))
    print("PASS T04 one-byte boundary; deletion becomes empty content")
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "sample.bin"
        path.write_bytes(data)
        check(suite_passed(run_suite(backend, read_sample(path))) and path.read_bytes() == data)
        rejects(ValueError, lambda: read_sample(Path(tmp)))
        rejects(ValueError, lambda: read_sample(Path(tmp) / "absent.bin"))
        path.write_bytes(b"")
        rejects(ValueError, lambda: read_sample(path))
    print("PASS T05 file snapshot, source unchanged and invalid file guards")
    rejects(ValueError, lambda: run_suite(backend, b""))
    rejects(ValueError, lambda: run_suite(backend, "abc"))
    rejects(ValueError, lambda: run_suite(backend, bytes(MAX_INPUT_BYTES+1)))
    rejects(ValueError, lambda: run_suite(backend, data, mode="hardware"))
    rejects(ValueError, lambda: run_suite(Backend(), data, mode="mock"))
    print("PASS T06 input bounds and explicit mode guards")
    with patch.object(backend, "verify", side_effect=BackendError("injected transport failure")):
        failed = run_suite(backend, data)
    check(len(failed) == 1 and failed[0].actual == "SYSTEM_ERROR" and not suite_passed(failed))
    print("PASS T07 injected system error is not signature rejection; suite stops")
    with patch.object(backend, "verify", return_value=VerifyResult(True, rows[0].metrics)):
        failed = run_suite(backend, data)
    check(len(failed) == 3 and failed[-1].actual == "VALID" and not suite_passed(failed))
    print("PASS T08 injected false acceptance detected; suite stops")
    check(not suite_passed(rows[:-1]) and not suite_passed(list(reversed(rows))))
    check(all(r.metrics is None or r.metrics.cycles == 0 for r in rows))
    with patch("p7_backend.subprocess.run", side_effect=AssertionError("No hardware allowed")):
        check(suite_passed(run_suite(backend, data)))
    print("PASS T09 complete ordered evidence, no mock timing and no hardware subprocess")
    # A failing second Sign (F17) must not be misreported as invalid signature.
    real_sign = backend.sign
    sign_calls = 0
    def fail_resign(*args):
        nonlocal sign_calls
        sign_calls += 1
        if sign_calls == 2:
            raise BackendError("injected re-sign failure")
        return real_sign(*args)
    with patch.object(backend, "sign", side_effect=fail_resign):
        failed = run_suite(backend, data)
    check(len(failed) == CASE_COUNT and failed[-1].actual == "SYSTEM_ERROR"
          and failed[-1].layer == "NO_VERIFY" and not suite_passed(failed))
    print("PASS T10 injected re-sign failure before Verify remains system error")
    print("PASS P7 FAULT SELFTEST 10/10 (MOCK ONLY; NO HARDWARE)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hardware", action="store_true", help="Explicit FPGA execution; requires board and R01 SOF")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("selftest")
    sub.add_parser("demo-text").add_argument("text")
    sub.add_parser("demo-file").add_argument("path")
    args = parser.parse_args()
    try:
        if args.command == "selftest":
            if args.hardware:
                raise ValueError("Selftest is mock only")
            selftest()
            return 0
        mode = "hardware" if args.hardware else "mock"
        data = (validate_data(args.text.encode("utf-8", errors="strict"))
                if args.command == "demo-text" else read_sample(args.path))
        backend = Backend() if args.hardware else MockBackend()
        print("mode=" + ("FPGA REQUESTED (P7 HARDWARE)" if args.hardware else "MOCK ONLY (NOT CROSS; NO HARDWARE)"), flush=True)
        print(f"input_bytes={len(data)} message_bytes={MSG_BYTES} container_bytes={CONTAINER_BYTES}", flush=True)
        rows = run_suite(backend, data, mode=mode, emit=lambda row: print_row(row, mode))
        count = sum(r.passed for r in rows)
        print(f"{'PASS' if suite_passed(rows) else 'FAIL'} P7 FAULT DEMO {count}/{CASE_COUNT} mode={mode} executed={len(rows)}", flush=True)
        return 0 if suite_passed(rows) else 1
    except Exception as exc:
        # No keys, entropy, input bytes or raw backend output are logged.
        print(f"FAIL P7 FAULTS: {type(exc).__name__}", file=sys.stderr, flush=True)
        return 1


if __name__ == "__main__":
    sys.exit(main())
