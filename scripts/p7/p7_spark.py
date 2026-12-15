"""P7.7: experimental outer signature for opaque SPARK report bytes.
NOT an implementation of SPARK group attestation or a standardized CROSS mode.
Mock is publicly forgeable. Only dummy data with mock. Hardware is explicit.
One verifier instance, one outstanding challenge, trusted gateway PK pinned by
caller. No network, persistent replay cache, or inner-proof verification.
"""
import argparse
from dataclasses import dataclass, field, replace
import hashlib
import math
from pathlib import Path
import secrets
import struct
import sys
import tempfile
import threading
import time
from unittest.mock import patch

from p7_backend import (Backend, BackendError, PROFILE, PK_BYTES, SK_BYTES,
                        MSG_BYTES, SIG_BYTES, Metrics, VerifyResult, require_bytes)
from p7_keys import generate_keypair, sign_message
from p7_mock import MockBackend
from p7_faults import read_sample, MAX_INPUT_BYTES
from p7_message import prepare_bytes

VERSION = 1
SCHEME = 1  # SHA-256 over DOMAIN + exact frame prefix and report
DOMAIN = b"CROSS-STUDIO/P7/SPARK-OUTER/SHA-256/v1\x00"
MAGIC = {"hardware": b"SPKCROSS", "mock": b"SPKMOCK!"}
SESSION_BYTES = 16
NONCE_BYTES = 32
HEADER = struct.Struct(">8sBBB16s32sI")
DEFAULT_TTL = 600.0  # host-monotonic seconds, lab JTAG budget, not vehicle deadline


class FrameError(ValueError):
    """Malformed or wrong-mode outer envelope."""


def _check_mode(mode):
    if mode not in MAGIC:
        raise ValueError("Unsupported mode")


def _check_backend(backend, mode):
    _check_mode(mode)
    cls = MockBackend if mode == "mock" else Backend
    if not isinstance(backend, cls):
        raise ValueError("Explicit backend/mode mismatch")


def _report(data):
    if not isinstance(data, bytes) or not 1 <= len(data) <= MAX_INPUT_BYTES:
        raise ValueError("Report must contain 1 to 8388608 bytes")
    return data


@dataclass(frozen=True)
class Challenge:
    session: bytes
    nonce: bytes

    def __post_init__(self):
        require_bytes(self.session, SESSION_BYTES, "session")
        require_bytes(self.nonce, NONCE_BYTES, "nonce")


@dataclass(frozen=True)
class Envelope:
    challenge: Challenge
    report: bytes = field(repr=False)
    signature: bytes = field(repr=False)
    mode: str = "mock"

    def __post_init__(self):
        if not isinstance(self.challenge, Challenge):
            raise ValueError("Expected Challenge")
        _report(self.report)
        require_bytes(self.signature, SIG_BYTES, "signature")
        _check_mode(self.mode)


def _prefix(challenge, report, mode):
    if not isinstance(challenge, Challenge):
        raise ValueError("Expected Challenge")
    _check_mode(mode)
    _report(report)
    return HEADER.pack(MAGIC[mode], VERSION, PROFILE, SCHEME, challenge.session,
                       challenge.nonce, len(report))


def digest(challenge, report, mode):
    """Bind version/profile/scheme/mode, challenge, length and exact proof bytes."""
    h = hashlib.sha256(DOMAIN)
    h.update(_prefix(challenge, report, mode))
    h.update(report)
    return require_bytes(h.digest(), MSG_BYTES, "outer digest")


def encode(envelope):
    if not isinstance(envelope, Envelope):
        raise ValueError("Expected Envelope")
    return (_prefix(envelope.challenge, envelope.report, envelope.mode)
            + envelope.report + envelope.signature)


def decode(raw, *, mode="mock"):
    _check_mode(mode)
    if not isinstance(raw, bytes) or not HEADER.size + SIG_BYTES + 1 <= len(raw) <= HEADER.size + SIG_BYTES + MAX_INPUT_BYTES:
        raise FrameError("Incorrect outer frame length")
    magic, version, profile, scheme, session, nonce, n = HEADER.unpack_from(raw)
    if (magic, version, profile, scheme) != (MAGIC[mode], VERSION, PROFILE, SCHEME):
        raise FrameError("Unsupported outer frame header or mode")
    if not 1 <= n <= MAX_INPUT_BYTES or len(raw) != HEADER.size + n + SIG_BYTES:
        raise FrameError("Incorrect encoded report length")
    return Envelope(Challenge(session, nonce), raw[HEADER.size:HEADER.size+n],
                    raw[HEADER.size+n:], mode)


def sign_report(backend, secret_key, challenge, report, *, mode="mock"):
    _check_backend(backend, mode)
    require_bytes(secret_key, SK_BYTES, "secret key")
    signed = sign_message(backend, secret_key, digest(challenge, report, mode))
    return Envelope(challenge, report, signed.signature, mode), signed.metrics


@dataclass(frozen=True)
class Outcome:
    status: str
    layer: str
    metrics: object = None


class OuterVerifier:
    """Pinned PK, local challenge lifetime, one-use acceptance, serialized calls.

    A valid outer signature does NOT establish valid inner SPARK proof.
    A rejected or failed verification does not consume an unexpired challenge.
    No persistence: restart requires issuing a fresh random challenge.
    """
    def __init__(self, backend, trusted_pk, *, mode="mock", ttl=DEFAULT_TTL,
                 clock=time.monotonic):
        _check_backend(backend, mode)
        self.backend = backend
        self.trusted_pk = require_bytes(trusted_pk, PK_BYTES, "trusted gateway key")
        if isinstance(ttl, bool) or not isinstance(ttl, (int, float)) or not math.isfinite(ttl) or ttl <= 0:
            raise ValueError("TTL must be positive and finite")
        self.mode, self.ttl, self._clock = mode, ttl, clock
        self._active = None
        self._deadline = 0.0
        self._lock = threading.Lock()

    def issue(self):
        with self._lock:
            now = self._clock()
            if self._active is not None and now < self._deadline:
                raise RuntimeError("An unexpired challenge is already outstanding")
            self._active = Challenge(secrets.token_bytes(SESSION_BYTES),
                                     secrets.token_bytes(NONCE_BYTES))
            self._deadline = now + self.ttl
            return self._active

    def verify(self, raw):
        # Lock spans backend call so concurrent repeats cannot both succeed.
        with self._lock:
            try:
                envelope = decode(raw, mode=self.mode)
            except FrameError:
                return Outcome("FORMAT_REJECTED", "PREFLIGHT")
            if self._active is None:
                return Outcome("NO_ACTIVE_CHALLENGE", "FRESHNESS")
            if self._clock() >= self._deadline:
                self._active = None
                return Outcome("EXPIRED", "FRESHNESS")
            if envelope.challenge != self._active:
                return Outcome("CHALLENGE_MISMATCH", "FRESHNESS")
            result = self.backend.verify(self.trusted_pk,
                                         digest(envelope.challenge, envelope.report, self.mode),
                                         envelope.signature)
            if (not isinstance(result, VerifyResult) or type(result.valid) is not bool
                    or not isinstance(result.metrics, Metrics)):
                raise BackendError("Invalid backend verification result")
            # Count time spent in the backend against the challenge lifetime.
            if self._clock() >= self._deadline:
                self._active = None
                return Outcome("EXPIRED", "FRESHNESS_AFTER_VERIFY", result.metrics)
            if not result.valid:
                return Outcome("OUTER_INVALID", "BACKEND", result.metrics)
            self._active = None
            return Outcome("OUTER_VALID", "BACKEND", result.metrics)


def _flip(raw, offset):
    return raw[:offset] + bytes([raw[offset] ^ 1]) + raw[offset+1:]


def _require(condition):
    if not condition:
        raise AssertionError("P7 SPARK outer check failed")


def _reject(error, func, *args, **kwargs):
    try:
        func(*args, **kwargs)
    except error:
        return
    raise AssertionError("Expected " + error.__name__)


def selftest():
    b = MockBackend()
    pair = b.keygen(bytes(SK_BYTES))
    other = b.keygen(bytes([1]) * SK_BYTES)
    report = bytes(range(256)) * 3 + bytes(54)  # synthetic 822-byte sample
    now = [100.0]
    def verifier(pk=pair.public_key):
        return OuterVerifier(b, pk, ttl=10, clock=lambda: now[0])
    v = verifier()
    c = v.issue()
    e, _ = sign_report(b, pair.secret_key, c, report)
    raw = encode(e)
    _require(HEADER.size == 63 and len(raw) == 12865 and raw[:11] == b"SPKMOCK!\x01\x09\x01")
    _require(raw[11:27] == c.session and raw[27:59] == c.nonce and raw[59:63] == (822).to_bytes(4, "big"))
    _require(decode(raw) == e and digest(c, report, "mock") == hashlib.sha256(DOMAIN + raw[:-SIG_BYTES]).digest())
    print("PASS T01 exact binary header, digest and round trip")
    with patch.object(b, "verify", wraps=b.verify) as probe:
        _require(v.verify(_flip(raw, HEADER.size)).status == "OUTER_INVALID")
        _require(v.verify(_flip(raw, len(raw)-1)).status == "OUTER_INVALID")
        _require(probe.call_count == 2)
    print("PASS T02 modified report and signature rejected by backend")
    with patch.object(b, "verify", wraps=b.verify) as probe:
        _require(v.verify(_flip(raw, 11)).status == "CHALLENGE_MISMATCH")
        _require(v.verify(_flip(raw, 27)).status == "CHALLENGE_MISMATCH")
        _require(probe.call_count == 0)
    print("PASS T03 session and nonce mismatch rejected before backend")
    with patch.object(b, "verify", wraps=b.verify) as probe:
        _require(v.verify(raw).status == "OUTER_VALID")
        _require(v.verify(raw).status == "NO_ACTIVE_CHALLENGE" and probe.call_count == 1)
    print("PASS T04 original outer accepted once; replay rejected")
    c2 = v.issue()
    _require(c2 != c and v.verify(raw).status == "CHALLENGE_MISMATCH")
    _reject(RuntimeError, v.issue)
    print("PASS T05 fresh challenge rejects old frame and prevents overwrite")
    w = verifier(other.public_key)
    wrong_challenge = w.issue()
    wrong, _ = sign_report(b, pair.secret_key, wrong_challenge, report)
    _require(w.verify(encode(wrong)).status == "OUTER_INVALID")
    print("PASS T06 independently pinned wrong key rejected")
    with patch.object(b, "verify", wraps=b.verify) as probe:
        for invalid in (raw[:-1], raw+b"!", _flip(raw, 0), _flip(raw, 8),
                        _flip(raw, 9), _flip(raw, 10), _flip(raw, 62)):
            _require(v.verify(invalid).status == "FORMAT_REJECTED")
        _require(probe.call_count == 0)
    print("PASS T07 malformed length, magic, version, profile and scheme rejected")
    _reject(FrameError, decode, raw, mode="hardware")
    _reject(ValueError, OuterVerifier, b, pair.public_key, mode="hardware")
    _reject(ValueError, sign_report, b, pair.secret_key, c, report, mode="hardware")
    _require(digest(c, report, "mock") != digest(c, report, "hardware"))
    print("PASS T08 explicit mock/hardware separation and signed mode")
    e2, _ = sign_report(b, pair.secret_key, c2, report)
    now[0] += 10
    with patch.object(b, "verify", wraps=b.verify) as probe:
        _require(v.verify(encode(e2)).status == "EXPIRED" and probe.call_count == 0)
    print("PASS T09 expired challenge rejected before backend")
    v = verifier()
    c = v.issue()
    e, _ = sign_report(b, pair.secret_key, c, report)
    real_verify = b.verify
    def slow_verify(*args):
        now[0] += 10
        return real_verify(*args)
    with patch.object(b, "verify", side_effect=slow_verify):
        _require(v.verify(encode(e)).status == "EXPIRED")
    print("PASS T10 expiration during backend call prevents acceptance")
    v = verifier()
    c = v.issue()
    e, _ = sign_report(b, pair.secret_key, c, report)
    raw = encode(e)
    with patch.object(b, "verify", side_effect=BackendError("injected")):
        _reject(BackendError, v.verify, raw)
    _require(v.verify(raw).status == "OUTER_VALID")
    print("PASS T11 system error propagated, not invalid or consumed")
    v = verifier()
    c = v.issue()
    ordinary = sign_message(b, pair.secret_key, prepare_bytes(report).message)
    _require(v.verify(encode(Envelope(c, report, ordinary.signature))).status == "OUTER_INVALID")
    print("PASS T12 ordinary file signature not accepted as SPARK outer signature")
    e, _ = sign_report(b, pair.secret_key, c, report)
    raw = encode(e)
    outcomes = []
    threads = [threading.Thread(target=lambda: outcomes.append(v.verify(raw).status)) for _ in range(2)]
    for t in threads: t.start()
    for t in threads: t.join()
    _require(sorted(outcomes) == ["NO_ACTIVE_CHALLENGE", "OUTER_VALID"])
    print("PASS T13 concurrent replay permits only one acceptance")
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "sample.bin"
        path.write_bytes(report)
        _require(read_sample(path) == report and path.read_bytes() == report)
        _reject(ValueError, digest, c, b"", "mock")
        _reject(ValueError, digest, c, bytes(MAX_INPUT_BYTES+1), "mock")
        _reject(ValueError, OuterVerifier, b, pair.public_key, ttl=float("nan"))
    print("PASS T14 report bounds, stable file and TTL guards")
    print("PASS P7 SPARK OUTER SELFTEST 14/14 (MOCK ONLY; NO INNER SPARK VERIFY)")


def demo(report, *, hardware=False, source="synthetic"):
    mode = "hardware" if hardware else "mock"
    backend = Backend() if hardware else MockBackend()
    _report(report)
    print(f"mode={mode.upper()} source={source} inner_spark_verify=NOT_EXECUTED")
    print("scope=outer signature and verifier-local freshness; NOT full SPARK")
    pair = generate_keypair(backend)
    verifier = OuterVerifier(backend, pair.public_key, mode=mode)
    challenge = verifier.issue()
    envelope, _ = sign_report(backend, pair.secret_key, challenge, report, mode=mode)
    raw = encode(envelope)
    print(f"report_bytes={len(report)} header_bytes={HEADER.size} signature_bytes={SIG_BYTES} frame_bytes={len(raw)} digest_bytes={MSG_BYTES}")
    def check(cid, label, frame, expected):
        result = verifier.verify(frame)
        if result.status != expected:
            raise AssertionError(f"{cid} expected={expected} actual={result.status}")
        timing = (f"cycles={result.metrics.cycles} core_ms={result.metrics.core_ms:.6f} transport_ms={result.metrics.host_ms}"
                  if hardware and result.metrics is not None else "cycles=N/A core_ms=N/A transport_ms=N/A")
        print(f"PASS {cid} {label} expected={expected} actual={result.status} layer={result.layer} {timing}")
    check("S01", "report mutation", _flip(raw, HEADER.size), "OUTER_INVALID")
    check("S02", "signature mutation", _flip(raw, len(raw)-1), "OUTER_INVALID")
    check("S03", "nonce mismatch", _flip(raw, 27), "CHALLENGE_MISMATCH")
    check("S04", "truncated frame", raw[:-1], "FORMAT_REJECTED")
    check("S05", "original outer frame", raw, "OUTER_VALID")
    check("S06", "replay same frame", raw, "NO_ACTIVE_CHALLENGE")
    fresh = verifier.issue()
    check("S07", "old frame in fresh session", raw, "CHALLENGE_MISMATCH")
    new_envelope, _ = sign_report(backend, pair.secret_key, fresh, report, mode=mode)
    check("S08", "new challenge outer frame", encode(new_envelope), "OUTER_VALID")
    print(f"PASS P7 SPARK OUTER DEMO 8/8 mode={mode} inner_spark_verify=NOT_EXECUTED")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hardware", action="store_true", help="explicit real FPGA use, no fallback")
    sub = parser.add_subparsers(dest="action", required=True)
    sub.add_parser("selftest")
    sub.add_parser("demo", help="synthetic 822-byte report, not an encoded SPARK proof")
    sub.add_parser("demo-file", help="opaque local report file; no inner verification").add_argument("path")
    args = parser.parse_args()
    try:
        if args.action == "selftest":
            if args.hardware:
                raise ValueError("Selftest is mock only")
            selftest()
        elif args.action == "demo":
            demo(bytes(range(256))*3 + bytes(54), hardware=args.hardware)
        else:
            demo(read_sample(args.path), hardware=args.hardware, source="opaque_file")
        return 0
    except Exception as exc:
        print(f"FAIL P7 SPARK OUTER: {type(exc).__name__}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
