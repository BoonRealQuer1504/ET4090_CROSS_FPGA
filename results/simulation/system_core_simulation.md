# P5.1 - Integrated computation subsystem simulation

Baseline: P4 commit `5d36821`.

Reference revision: `7e9a4d93ab072b7c59f89589d0eb2d90751330fb`.

| Job | Operation | Owner | Input transfers | Output transfers | SHAKE calls | RAM writes | Cycles |
|---:|---|---:|---:|---:|---:|---:|---:|
| 0 | Sampling (SHAKE128) | 0 | 32 | 254 | 1 | 0 | 774 |
| 1 | Challenge2 | 1 | 32 | 157 | 1 | 0 | 1893 |
| 2 | Seed Tree Expansion | 2 | 48 | 628 | 5 | 648 | 7153 |
| 3 | Merkle Tree Construction | 2 | 1256 | 8 | 5 | 1296 | 10057 |
| 4 | SeedPath | 2 | 0 | 328 | 0 | 0 | 2025 |
| 5 | TreeProof | 2 | 0 | 656 | 0 | 0 | 3665 |
| 6 | RebuildLeaves | 2 | 328 | 328 | 0 | 328 | 2909 |
| 7 | RecomputeRoot | 2 | 656 | 8 | 5 | 696 | 10179 |
| 8 | Raw SHAKE128 + DSC | 3 | 28 | 32 | 1 | 0 | 110 |
| 9 | Sampling (SHAKE256) | 0 | 32 | 374 | 1 | 0 | 1105 |

- PASS: 10/10 valid transactions without reset.
- PASS: 5 competing starts rejected.
- PASS: 39880 concurrent arithmetic comparisons.
- PASS: 3407 output stall cycles.
- Sample tail bytes checked separately.
- RAM write data, bank and address checked.
- RecomputeRoot rewrites the root and executes five SHAKE calls.
- No testbench RAM preload.
- Reconstruction consumes the actual captured path/proof.
- Recomputed root matches both captured root and reference.

Scope: transaction integration, not complete KeyGen/Sign/Verify.

Tree profile 0/case 0 is tested.
Disclosure and Challenge2 use independently verified challenge vectors.
