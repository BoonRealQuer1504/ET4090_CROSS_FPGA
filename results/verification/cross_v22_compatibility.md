# P3.EVAL.4 - CROSS v2.2 Compatibility Audit

## 1. Baseline

The functional Sample Unit was verified on DE2-115.

- Hardware test: 8/8 PASS
- Baseline commit: 8bc077d
- Clock: 50 MHz

## 2. Compatibility Assessment

| Feature | Status |
|---|---|
| Keccak-f1600 | Verified |
| SHAKE128 / SHAKE256 | Verified |
| Basic rejection sampling | Verified |
| FIFO and backpressure | Verified |
| Domain separation | Integration required |
| Reference randomness budgets | Integration required |
| Nonzero field sampling | Additional RTL required |
| Fisher-Yates sampling | Additional RTL required |
| Official C differential test | Pending |

## 3. Software Audit Model

- Python hashlib SHAKE
- Little-endian bit extraction
- Domain separation
- Uniform field sampling
- Nonzero field sampling
- Fixed byte extraction boundaries
- Fixed-weight Fisher-Yates shuffle
- Budget exhaustion detection

Generated data:

tb/sampling/vectors/cross_v22_audit.json

The audit labels, sample counts and demonstration
randomness budgets are synthetic test parameters,
not official CROSS parameter-set constants.

## 4. References

[1] Karl et al., High-Performance FPGA Accelerator
    for the Post-quantum Signature Scheme CROSS,
    IACR ePrint 2025/1161, Section 3.4,
    Figures 4 and 5.
    https://eprint.iacr.org/2025/1161

[2] CROSS Technical Specification v2.2,
    Sections 2.3 and 5.1.
    https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

[3] CROSS Reference Implementation.
    https://github.com/CROSS-signature/CROSS-implementation

## 5. Conclusion

The existing hardware baseline remains valid for
functional testing.

Full CROSS interoperability has not yet been verified.

Additional RTL features and differential testing against
the official C reference implementation are required.
