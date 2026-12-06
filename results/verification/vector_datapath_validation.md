# P5.2 - Vector and Matrix Arithmetic Datapath

## Objective

Integrate vector operations, exponentiation,
systematic matrix multiplication and retained
matrix memory with the existing P5.1 System Core.

## Functional verification

- CROSS profiles: 18/18
- Successful transactions: 126
- Input transfers: 124440
- Output comparisons: 10419
- Chained transactions: 54
- Output stall cycles: 15195
- Invalid commands and operands: PASS
- Busy-start handling: PASS
- Matrix profile validation: PASS
- Failed matrix reload: PASS
- Reset during matrix load: PASS

## Quartus evaluation

Device: EP4CE115F29C7

Target clock: 50 MHz

| Resource | Usage |
|---|---|
| Total logic elements | 20,310 / 114,480 ( 18 % ) |
| Total registers | 8355 |
| Total memory bits | 1,445,199 / 3,981,312 ( 36 % ) |
| M9Ks | 193 / 432 ( 45 % ) |
| Embedded Multiplier 9-bit elements | 1 / 532 ( < 1 % ) |

- Restricted evaluation Fmax: 64.79 MHz
- Worst setup slack: 4.566 ns
- Worst hold slack: 0.166 ns

## Scope and limitations

The arithmetic model uses synthetic matrices
and previously verified sampling vectors.

The result is not an end-to-end CROSS KeyGen,
Sign or Verify implementation.

Matrix and vector calculations reuse one
existing arithmetic pipeline sequentially.

The virtual-pin evaluation is not final board
timing sign-off.

Reset invalidates matrix metadata but does
not securely erase matrix RAM.

Status of unconstrained-path notices:
Present.

## Conclusion

PASS: functional regression and constrained
50 MHz Quartus evaluation.
