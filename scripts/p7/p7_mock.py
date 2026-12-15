"""P7.4A: deliberately insecure, stateless application test double.
NOT CROSS, NOT a digital signature scheme, NOT a hardware simulator.
Anyone with the public key can reproduce the mock signature. Never use real
keys or sensitive data here. Persist only explicitly labelled mock artifacts.
Run selftest or demo-text/demo-file without Quartus, ModelSim or FPGA.
"""
import argparse
import hashlib
import hmac
from pathlib import Path
import sys
import tempfile
from unittest.mock import patch

from p7_backend import (
    PROFILE, SK_BYTES, PK_BYTES, ENTROPY_BYTES, MSG_BYTES, SIG_BYTES,
    KeyPair, SignResult, VerifyResult, Metrics, require_bytes,
)
from p7_keys import generate_keypair, sign_message, save_keypair, load_keypair
from p7_message import prepare_text, prepare_file, prepare_bytes
from p7_signature import (
    make_envelope, save_signature, load_signature, verify_prepared,
    encode, decode, SignatureFormatError, PublicKeyMismatch,
)

MOCK_DOMAIN = b"CROSS-STUDIO/P7/MOCK-ONLY/v1\x00"


def _expand(label, data, size):
    return hashlib.shake_256(MOCK_DOMAIN + label + b"\x00" + data).digest(size)


def _public_key(secret_key):
    return _expand(b"PK", secret_key, PK_BYTES)


def _payload(public_key, entropy, message):
    # Publicly reproducible by design: this has NO authenticity guarantee.
    return _expand(b"PAYLOAD", public_key + entropy + message,
                   SIG_BYTES - ENTROPY_BYTES)


def _metrics(input_bytes, output_bytes):
    # Zero timing fields mean unavailable, NOT measured zero latency.
    return Metrics(PROFILE, input_bytes, output_bytes, 0, 0.0, 0)


class MockBackend:
    """Same method/result interface as Backend, but no transport or CROSS."""
    mode = "mock"

    def keygen(self, seed):
        require_bytes(seed, SK_BYTES, "seed")
        sk = _expand(b"SK", seed, SK_BYTES)
        return KeyPair(sk, _public_key(sk), _metrics(SK_BYTES, SK_BYTES + PK_BYTES))

    def sign(self, secret_key, entropy, message):
        require_bytes(secret_key, SK_BYTES, "secret key")
        require_bytes(entropy, ENTROPY_BYTES, "entropy")
        require_bytes(message, MSG_BYTES, "message")
        signature = entropy + _payload(_public_key(secret_key), entropy, message)
        return SignResult(signature, _metrics(SK_BYTES + ENTROPY_BYTES + MSG_BYTES,
                                              SIG_BYTES))

    def verify(self, public_key, message, signature):
        require_bytes(public_key, PK_BYTES, "public key")
        require_bytes(message, MSG_BYTES, "message")
        require_bytes(signature, SIG_BYTES, "signature")
        entropy = signature[:ENTROPY_BYTES]
        valid = hmac.compare_digest(signature[ENTROPY_BYTES:],
                                    _payload(public_key, entropy, message))
        return VerifyResult(valid, _metrics(PK_BYTES + MSG_BYTES + SIG_BYTES, 0))


def _check(condition):
    if not condition:
        raise AssertionError("mock self-test comparison failed")


def _reject(error, function, *args, **kwargs):
    try:
        function(*args, **kwargs)
    except error:
        return
    raise AssertionError(f"Expected {error.__name__}")


def _flip(data, offset):
    return data[:offset] + bytes([data[offset] ^ 1]) + data[offset + 1:]


def selftest():
    backend = MockBackend()
    seed = bytes(range(SK_BYTES))
    entropy = bytes(range(ENTROPY_BYTES))
    prepared = prepare_text("Hello FPGA")
    message = prepared.message
    pair = backend.keygen(seed)
    other = backend.keygen(_flip(seed, 0))
    _check(isinstance(pair, KeyPair) and len(pair.secret_key) == SK_BYTES
           and len(pair.public_key) == PK_BYTES and backend.keygen(seed) == pair
           and pair.public_key != other.public_key and pair.secret_key != other.secret_key)
    print("PASS T01 deterministic mock KeyGen and distinct keys")

    signed = backend.sign(pair.secret_key, entropy, message)
    sig = signed.signature
    _check(isinstance(signed, SignResult) and len(sig) == SIG_BYTES
           and sig[:ENTROPY_BYTES] == entropy
           and backend.sign(pair.secret_key, entropy, message) == signed)
    print("PASS T02 deterministic mock Sign and exact byte layout")

    _check(MockBackend().verify(pair.public_key, message, sig).valid is True)
    print("PASS T03 valid signature accepted by fresh backend instance")

    sig2 = backend.sign(pair.secret_key, _flip(entropy, 0), message).signature
    _check(sig2 != sig and backend.verify(pair.public_key, message, sig2).valid)
    print("PASS T04 changed entropy produces another accepted mock signature")

    for altered in (prepare_text("Hello FPGB").message, _flip(message, 0)):
        _check(backend.verify(pair.public_key, altered, sig).valid is False)
    print("PASS T05 modified message rejected")

    _check(backend.verify(other.public_key, message, sig).valid is False)
    print("PASS T06 wrong public key rejected by mock verifier")

    for offset in (0, ENTROPY_BYTES - 1, ENTROPY_BYTES, SIG_BYTES // 2, SIG_BYTES - 1):
        _check(backend.verify(pair.public_key, message, _flip(sig, offset)).valid is False)
    print("PASS T07 signature mutations across entropy and payload rejected")

    for bad in (b"", seed[:-1], seed + b"x", bytearray(seed)):
        _reject(ValueError, backend.keygen, bad)
        _reject(ValueError, backend.sign, bad, entropy, message)
    for bad in (entropy[:-1], entropy + b"x", bytearray(entropy)):
        _reject(ValueError, backend.sign, pair.secret_key, bad, message)
    for bad in (message[:-1], message + b"x", bytearray(message)):
        _reject(ValueError, backend.sign, pair.secret_key, entropy, bad)
        _reject(ValueError, backend.verify, pair.public_key, bad, sig)
    for bad in (pair.public_key[:-1], pair.public_key + b"x", bytearray(pair.public_key)):
        _reject(ValueError, backend.verify, bad, message, sig)
    for bad in (sig[:-1], sig + b"x", bytearray(sig)):
        _reject(ValueError, backend.verify, pair.public_key, message, bad)
    print("PASS T08 strict input type and length guards")

    verified = backend.verify(pair.public_key, message, sig)
    for result, sizes in ((pair, (32, 86)), (signed, (112, 11980)),
                          (verified, (12066, 0))):
        m = result.metrics
        _check(m.profile == PROFILE and (m.input_bytes, m.output_bytes) == sizes
               and (m.cycles, m.core_ms, m.host_ms) == (0, 0.0, 0))
    print("PASS T09 API metrics sizes and unavailable timing sentinel")

    # Use real application helpers, not direct mock-only plumbing.
    with patch("p7_keys.secrets.token_bytes", side_effect=[seed, entropy]) as rng:
        generated = generate_keypair(backend)
        generated_sig = sign_message(backend, generated.secret_key, message)
        _check(generated == pair and generated_sig == signed and rng.call_count == 2)
    print("PASS T10 integration with key lifecycle helpers")

    envelope = make_envelope(pair.public_key, sig, mode=backend.mode)
    raw = encode(envelope)
    _check(raw[:8] == b"CROSSMCK" and decode(raw, mode="mock") == envelope)
    _reject(SignatureFormatError, decode, raw)
    _reject(SignatureFormatError, verify_prepared, backend, pair.public_key,
            prepared, envelope)
    _reject(PublicKeyMismatch, verify_prepared, backend, other.public_key,
            prepared, envelope, mode="mock")
    print("PASS T11 explicit mock container and preflight guards")

    with tempfile.TemporaryDirectory(prefix="cross-p7-mock-") as temp:
        root = Path(temp)
        # Binary fixture, not an actual decoded image. No real keys on disk.
        original = bytes(range(256)) * 8193 + b"tail"
        file = root / "sample.bin"
        file.write_bytes(original)
        prep = prepare_file(file)
        _check(prep == prepare_bytes(original))
        save_keypair(root / "mock-keys", pair)
        keys = load_keypair(root / "mock-keys")
        file_sig = sign_message(backend, keys.secret_key, prep.message)
        path = root / "sample.mock.crosssig"
        save_signature(path, make_envelope(keys.public_key, file_sig.signature, mode="mock"))
        loaded = load_signature(path, mode="mock")
        _check(verify_prepared(MockBackend(), keys.public_key, prepare_file(file),
                               loaded, mode="mock").valid is True)
        file.write_bytes(_flip(original, len(original) - 1))
        _check(verify_prepared(MockBackend(), keys.public_key, prepare_file(file),
                               loaded, mode="mock").valid is False)
    print("PASS T12 file, key and container persistence; changed file rejected")

    # Deliberately show that the test double is forgeable without a secret.
    # This guards against describing mock acceptance as cryptographic security.
    public_only = entropy + _payload(pair.public_key, entropy, message)
    _check(public_only == sig and backend.verify(pair.public_key, message, public_only).valid)
    print("PASS T13 mock is publicly reproducible (NOT cryptographic security)")

    with patch("p7_backend.subprocess.run", side_effect=AssertionError("Unexpected process")):
        _check(MockBackend().verify(pair.public_key, message, sig).valid)
    print("PASS T14 no hardware subprocess for mock verification")
    print("PASS P7 MOCK SELFTEST 14/14 (NOT CROSS; NO HARDWARE)")


def demo(prepared):
    backend = MockBackend()
    pair = generate_keypair(backend)
    signed = sign_message(backend, pair.secret_key, prepared.message)
    envelope = make_envelope(pair.public_key, signed.signature, mode="mock")
    with tempfile.TemporaryDirectory(prefix="cross-p7-demo-") as temp:
        path = Path(temp) / "demo.mock.crosssig"
        save_signature(path, envelope)
        loaded = load_signature(path, mode="mock")
        valid = verify_prepared(MockBackend(), pair.public_key, prepared, loaded, mode="mock")
        from p7_message import PreparedMessage
        changed = PreparedMessage(_flip(prepared.message, 0), prepared.byte_count)
        invalid = verify_prepared(MockBackend(), pair.public_key, changed, loaded, mode="mock")
        _check(valid.valid is True and invalid.valid is False)
        print("mode=MOCK ONLY (NOT CROSS; NO HARDWARE)")
        print(f"input_bytes={prepared.byte_count}")
        print(f"message_bytes={len(prepared.message)}")
        print(f"signature_bytes={len(signed.signature)}")
        print(f"container_bytes={path.stat().st_size}")
        print("MOCK VERIFY original=VALID")
        print("MOCK VERIFY flipped_digest=INVALID")
        print("fpga_cycles=N/A fpga_core_ms=N/A host_transport_ms=N/A")
    print("PASS P7 MOCK DEMO (temporary artifacts removed)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("selftest")
    sub.add_parser("demo-text").add_argument("text")
    sub.add_parser("demo-file").add_argument("path", type=Path)
    args = parser.parse_args()
    try:
        if args.command == "selftest":
            selftest()
        elif args.command == "demo-text":
            demo(prepare_text(args.text))
        else:
            demo(prepare_file(args.path))
        return 0
    except Exception as exc:
        print(f"FAIL P7 MOCK: {type(exc).__name__}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
