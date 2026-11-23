# P3.1 - Keccak-f[1600] and SHAKE Theory

## 1. Purpose

Study the cryptographic primitives required by the
CROSS FPGA Sample Unit before implementing RTL.

## 2. Keccak-f[1600]

- State width: 1600 bits.
- State organization: 5 x 5 lanes.
- Lane width: 64 bits.
- Number of rounds: 24.
- Round steps: Theta, Rho, Pi, Chi, Iota.

A lane A[x,y] can be indexed using x + 5*y.

## 3. Round Transformations

Theta:
- XOR lanes in each column.
- Mix neighboring columns.

Rho:
- Rotate bits within each 64-bit lane.

Pi:
- Permute lane positions.

Chi:
- Apply nonlinear bitwise operations.

Iota:
- XOR the round constant into lane A[0,0].

## 4. SHAKE and Sponge

SHAKE uses Keccak-f[1600] in a sponge construction.

Absorb:
- Apply SHAKE padding.
- XOR input blocks into the rate portion.
- Perform Keccak-f[1600].

Squeeze:
- Read output from the rate portion.
- Permute again when more output is needed.

| Parameter | SHAKE128 | SHAKE256 |
|---|---:|---:|
| State width | 1600 | 1600 |
| Rate bits | 1344 | 1088 |
| Rate bytes | 168 | 136 |
| Capacity bits | 256 | 512 |
| Rounds | 24 | 24 |

For byte-aligned messages, SHAKE uses
delimited suffix 0x1F and the final padding bit.

## 5. Important Distinctions

- Keccak-f[1600] is a permutation.
- Sponge is the absorb/squeeze construction.
- SHAKE128 and SHAKE256 are standardized XOFs.
- SHAKE is deterministic and is not a hardware TRNG.
- CROSS adds its own 16-bit domain identifier.

## 6. References

[1] High-Performance FPGA Accelerator for CROSS,
    2025-1161.pdf, Sections 2.1, 3.1-3.4.

[2] NIST FIPS 202, Sections 3, 5, 6.
    https://csrc.nist.gov/pubs/fips/202/final

[3] Keccak Team, Specifications Summary.
    https://keccak.team/keccak_specs_summary.html
