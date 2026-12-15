"""P7.3B: detached CROSS Studio v1 signature container (Profile 9).
This is an application-specific format, not an official CROSS encoding.
No key, digest, file name or trusted identity is embedded in the container.
Mock containers have distinct magic and must be explicitly selected.
Run: python scripts/p7/p7_signature.py selftest (no board or Quartus).
"""
import argparse
from dataclasses import dataclass, field
import hmac
from pathlib import Path
import struct
import sys
import tempfile
from unittest.mock import patch

from p7_backend import PROFILE, PK_BYTES, SIG_BYTES, Metrics, VerifyResult, require_bytes
from p7_keys import public_key_fingerprint
from p7_message import HASH_SCHEME, PreparedMessage, prepare_bytes

VERSION = 1
SCHEME_ID = 1  # exact HASH_SCHEME from p7_message.py
MAGIC = {"hardware": b"CROSSSIG", "mock": b"CROSSMCK"}
HEADER = struct.Struct(">8sBBB32s")
HEADER_BYTES = HEADER.size
CONTAINER_BYTES = HEADER_BYTES + SIG_BYTES


class SignatureFormatError(ValueError):
    """Malformed, unsupported or wrong-mode signature container."""


class PublicKeyMismatch(ValueError):
    """Supplied public key does not match the container's fingerprint."""


def _check_mode(mode):
    if not isinstance(mode, str) or mode not in MAGIC:
        raise SignatureFormatError("Unsupported signature mode")


@dataclass(frozen=True)
class SignatureEnvelope:
    fingerprint: bytes
    signature: bytes = field(repr=False)
    mode: str = "hardware"

    def __post_init__(self):
        _check_mode(self.mode)
        require_bytes(self.fingerprint, 32, "public key fingerprint")
        require_bytes(self.signature, SIG_BYTES, "signature")

    @property
    def fingerprint_hex(self):
        return self.fingerprint.hex()


def make_envelope(public_key, signature, *, mode="hardware"):
    """Package raw signature and identifier of the independently supplied PK.

    Packaging does not prove the signature is valid or that the key matches
    the signing key. The mode is a format label, not hardware attestation.
    """
    require_bytes(public_key, PK_BYTES, "public key")
    return SignatureEnvelope(bytes.fromhex(public_key_fingerprint(public_key)),
                             signature, mode)


def encode(envelope):
    if not isinstance(envelope, SignatureEnvelope):
        raise TypeError("envelope must be SignatureEnvelope")
    return HEADER.pack(MAGIC[envelope.mode], VERSION, PROFILE, SCHEME_ID,
                       envelope.fingerprint) + envelope.signature


def decode(raw, *, mode="hardware"):
    """Strict, bounded parser. No format auto-detection or fallback to mock."""
    _check_mode(mode)
    if not isinstance(raw, bytes) or len(raw) != CONTAINER_BYTES:
        raise SignatureFormatError(f"Container must be exactly {CONTAINER_BYTES} bytes")
    magic, version, profile, scheme, fingerprint = HEADER.unpack_from(raw)
    if magic != MAGIC[mode]:
        raise SignatureFormatError("Incorrect magic or signature mode")
    if (version, profile, scheme) != (VERSION, PROFILE, SCHEME_ID):
        raise SignatureFormatError("Unsupported version, profile or hash scheme")
    return SignatureEnvelope(fingerprint, raw[HEADER_BYTES:], mode)


def _write_all(handle, raw):
    if handle.write(raw) != len(raw):
        raise OSError("Short signature write")


def save_signature(path, envelope):
    """Create a new detached container; never overwrite existing files.

    Best-effort rollback on ordinary I/O failures. Use a trusted directory;
    this is not a crash-atomic write or protection against hostile writers.
    """
    raw = encode(envelope)
    path = Path(path).expanduser()
    created = False
    try:
        with path.open("xb") as handle:
            created = True
            _write_all(handle, raw)
    except BaseException:
        if created:
            try:
                path.unlink()
            except OSError:
                pass
        raise
    return path


def load_signature(path, *, mode="hardware"):
    _check_mode(mode)
    path = Path(path).expanduser()
    if not path.is_file():
        raise ValueError("Signature must be an existing regular file")
    with path.open("rb") as handle:
        raw = handle.read(CONTAINER_BYTES + 1)
    return decode(raw, mode=mode)


def signature_for_verification(envelope, public_key, *, mode="hardware"):
    """Check format mode and key fingerprint before returning raw signature.

    Trust in the public key must be established independently by the caller.
    Fingerprint match alone is not signature verification.
    """
    _check_mode(mode)
    if not isinstance(envelope, SignatureEnvelope):
        raise TypeError("envelope must be SignatureEnvelope")
    if envelope.mode != mode:
        raise SignatureFormatError("Signature mode mismatch")
    require_bytes(public_key, PK_BYTES, "public key")
    expected = bytes.fromhex(public_key_fingerprint(public_key))
    if not hmac.compare_digest(expected, envelope.fingerprint):
        raise PublicKeyMismatch("Public key fingerprint mismatch")
    return envelope.signature


def verify_prepared(backend, public_key, prepared, envelope, *, mode="hardware"):
    """Verify actual prepared content, not an untrusted digest in a file.

    The caller must select the matching backend. A format label is not proof
    that FPGA or a particular implementation generated the signature.
    Return backend VerifyResult (valid True/False); transport errors propagate.
    """
    if not isinstance(prepared, PreparedMessage):
        raise TypeError("prepared must be PreparedMessage")
    signature = signature_for_verification(envelope, public_key, mode=mode)
    result = backend.verify(public_key, prepared.message, signature)
    if not isinstance(result, VerifyResult) or type(result.valid) is not bool:
        raise TypeError("Unexpected backend verification result")
    return result


def _check(condition):
    if not condition:
        raise AssertionError("self-test comparison failed")


def _reject(error, function, *args, **kwargs):
    try:
        function(*args, **kwargs)
    except error:
        return
    raise AssertionError(f"Expected {error.__name__}")


class _TestVerifier:
    """Test double only: equality checks, NOT a cryptographic signature."""
    def __init__(self, pk, message, signature):
        self.expected = (pk, message, signature)
        self.calls = []

    def verify(self, pk, message, signature):
        self.calls.append((pk, message, signature))
        return VerifyResult(self.calls[-1] == self.expected,
                            Metrics(PROFILE, PK_BYTES + len(message) + SIG_BYTES,
                                    0, 0, 0.0, 0))


def selftest():
    pk = bytes(range(PK_BYTES))
    signature = (bytes(range(256)) * ((SIG_BYTES + 255) // 256))[:SIG_BYTES]
    original = make_envelope(pk, signature)
    raw = encode(original)
    _check(HEADER_BYTES == 43 and CONTAINER_BYTES == 12023)
    _check(raw[:11] == b"CROSSSIG\x01\x09\x01")
    _check(raw[11:43].hex() == public_key_fingerprint(pk))
    _check(raw[43:] == signature and len(raw) == CONTAINER_BYTES)
    print("PASS T01 exact header layout and binary payload")

    _check(decode(raw) == original and encode(decode(raw)) == raw)
    print("PASS T02 encode/decode round trip")

    for bad in (b"", raw[:-1], raw + b"\x00", bytearray(raw)):
        _reject(SignatureFormatError, decode, bad)
    print("PASS T03 truncated, oversized and non-bytes rejection")

    for index in (0, 8, 9, 10):
        mutated = bytearray(raw)
        mutated[index] ^= 0x80
        _reject(SignatureFormatError, decode, bytes(mutated))
    print("PASS T04 magic, version, profile and scheme rejection")

    _reject(ValueError, make_envelope, pk[:-1], signature)
    _reject(ValueError, make_envelope, pk, signature[:-1])
    _reject(ValueError, SignatureEnvelope, b"F" * 31, signature)
    _reject(SignatureFormatError, make_envelope, pk, signature, mode="unknown")
    print("PASS T05 key, fingerprint, signature and mode guards")

    mock = make_envelope(pk, signature, mode="mock")
    mock_raw = encode(mock)
    _check(mock_raw[:8] == b"CROSSMCK" and decode(mock_raw, mode="mock") == mock)
    _reject(SignatureFormatError, decode, mock_raw)
    _reject(SignatureFormatError, decode, raw, mode="mock")
    _reject(SignatureFormatError, signature_for_verification, mock, pk)
    print("PASS T06 explicit mock/hardware format separation")

    _check(signature_for_verification(original, pk) == signature)
    wrong_pk = bytes([pk[0] ^ 1]) + pk[1:]
    _reject(PublicKeyMismatch, signature_for_verification, original, wrong_pk)
    altered_fp = bytearray(raw)
    altered_fp[11] ^= 1
    _reject(PublicKeyMismatch, signature_for_verification, decode(bytes(altered_fp)), pk)
    print("PASS T07 independent public key and fingerprint checks")

    with tempfile.TemporaryDirectory(prefix="cross p7 sig ") as folder:
        base = Path(folder)
        path = base / "test file.crosssig"
        _check(save_signature(path, original) == path)
        _check(path.read_bytes() == raw and load_signature(path) == original)
        print("PASS T08 detached file save/load round trip")

        _reject(FileExistsError, save_signature, path, mock)
        _check(path.read_bytes() == raw)
        print("PASS T09 existing signature file not overwritten")

        _reject(ValueError, load_signature, base / "missing.crosssig")
        _reject(ValueError, load_signature, base)
        bad = base / "bad.crosssig"
        bad.write_bytes(raw + b"\x00" * 10000)
        _reject(SignatureFormatError, load_signature, bad)
        print("PASS T10 missing, directory and oversized file rejection")

        failed = base / "failed.crosssig"
        def fail_write(handle, data):
            handle.write(data[:10])
            raise OSError("injected write failure")
        with patch(__name__ + "._write_all", side_effect=fail_write):
            _reject(OSError, save_signature, failed, original)
        _check(not failed.exists() and path.read_bytes() == raw)
        print("PASS T11 partial write rollback")

    prepared = prepare_bytes(b"abc")
    fake = _TestVerifier(pk, prepared.message, signature)
    _check(verify_prepared(fake, pk, prepared, mock, mode="mock").valid is True)
    _check(fake.calls[-1] == (pk, prepared.message, signature))
    _check(verify_prepared(fake, pk, prepare_bytes(b"abd"), mock, mode="mock").valid is False)
    changed = make_envelope(pk, bytes([signature[0] ^ 1]) + signature[1:], mode="mock")
    _check(verify_prepared(fake, pk, prepared, changed, mode="mock").valid is False)
    print("PASS T12 actual prepared bytes forwarded; mock accept/reject")

    count = len(fake.calls)
    _reject(PublicKeyMismatch, verify_prepared, fake, wrong_pk, prepared, mock, mode="mock")
    _reject(SignatureFormatError, verify_prepared, fake, pk, prepared, mock)
    _reject(TypeError, verify_prepared, fake, pk, b"abc", mock, mode="mock")
    _check(len(fake.calls) == count)
    with patch.object(fake, "verify", side_effect=RuntimeError("transport failure")):
        _reject(RuntimeError, verify_prepared, fake, pk, prepared, mock, mode="mock")
    with patch.object(fake, "verify", return_value=VerifyResult(1, None)):
        _reject(TypeError, verify_prepared, fake, pk, prepared, mock, mode="mock")
    print("PASS T13 preflight guards and backend error propagation")
    print("PASS P7 SIGNATURE SELFTEST 13/13 (HOST + TEST DOUBLE ONLY)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("selftest")
    inspect = sub.add_parser("inspect", help="Inspect format only; does not verify")
    inspect.add_argument("path")
    inspect.add_argument("--mock", action="store_true", help="Require mock format")
    args = parser.parse_args()
    try:
        if args.command == "selftest":
            selftest()
        else:
            envelope = load_signature(args.path, mode="mock" if args.mock else "hardware")
            print(f"mode={envelope.mode} (untrusted format label)")
            print(f"version={VERSION}\nprofile={PROFILE}\nscheme={HASH_SCHEME}")
            print(f"fingerprint={envelope.fingerprint_hex}")
            print(f"signature_bytes={SIG_BYTES}\ncontainer_bytes={CONTAINER_BYTES}")
            print("FORMAT OK; signature validity NOT CHECKED")
        return 0
    except Exception as exc:
        print(f"FAIL P7 SIGNATURE: {type(exc).__name__}", file=sys.stderr, flush=True)
        return 1


if __name__ == "__main__":
    sys.exit(main())
