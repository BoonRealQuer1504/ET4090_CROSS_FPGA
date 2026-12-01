# P4.4 - Tree Compression and Reconstruction

## 1. Objective

Implement and verify the four CROSS tree disclosure
and reconstruction operations.

## 2. Architecture

- SeedPath
- RebuildLeaves
- TreeProof
- RecomputeRoot
- Shared SHAKE and dual-bank tree memory
- Synchronous flag RAM
- AND/OR tree traversal
- Fixed-size payloads with zero padding checks

## 3. Reference Verification

Reference revision:
7e9a4d93ab072b7c59f89589d0eb2d90751330fb

| Function | Result |
|---|---|
| SeedPath | 36/36 PASS |
| RebuildLeaves | 36/36 PASS |
| TreeProof | 36/36 PASS |
| RecomputeRoot | 36/36 PASS |

## 4. RTL Simulation

| Test | Result |
|---|---:|
| Parameter sets | 18/18 PASS |
| Challenge vectors | 36/36 PASS |
| Successful transactions | 144 |
| Nonzero padding rejections | 48 |
| Input payload words | 104376 |
| Output word comparisons | 175812 |
| RAM word comparisons | 200586 |
| SHAKE invocations | 11296 |
| Output stall cycles | 230496 |
| Invalid profile | PASS |
| Invalid payload length | PASS |
| Invalid weight | PASS |
| Reset recovery | PASS |
| Busy-start handling | PASS |
| Poisoned RAM reconstruction | PASS |

Simulation clock: 50 MHz.

The latest simulation run passed. Earlier debugging
attempts remain available in the raw transcript.

## 5. Evidence

- seed_reconstruction_waveform.png
- merkle_reconstruction_waveform.png

## 6. References

- CROSS Technical Specification v2.2.
- Official CROSS C reference implementation.
- IACR ePrint 2025/1161.

## 7. Conclusion

All four tree operations passed functional RTL
verification for the tested CROSS configurations.

Integrated control, resource evaluation, timing,
and physical hardware testing remain in P4.EVAL.
