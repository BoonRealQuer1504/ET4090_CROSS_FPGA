# P4.3 - Merkle Tree Unit

## 1. Objective

Implement and verify CROSS v2.2 TreeRoot.

## 2. Architecture

- Bottom-up tree traversal
- Binary and four-group tree configurations
- Shared SHAKE128 / SHAKE256
- Domain separation: 0x8000
- Shared 32-bit hash memory bank
- Ready/valid interfaces
- Digest lengths: 32, 48 and 64 bytes

## 3. Reference Verification

Reference revision:
7e9a4d93ab072b7c59f89589d0eb2d90751330fb

- Parameter sets: 18/18 PASS
- Root comparisons: 36/36 PASS
- Complete binary trees: 24/24 PASS

SPEED intermediate nodes are checked against the
Python model whose root is verified against C.

## 4. RTL Simulation Results

| Test | Result |
|---|---:|
| Parameter sets | 18/18 PASS |
| Transactions | 36/36 PASS |
| RAM word comparisons | 319288 |
| Commitment input words | 177352 |
| Root word comparisons | 432 |
| SHAKE invocations | 11296 |
| SHAKE message bytes | 1275424 |
| SHAKE digest bytes | 567744 |
| Output stall cycles | 796 |
| Invalid profile | PASS |
| Busy-start ignored | PASS |
| Reset recovery | PASS |

Simulation clock: 50 MHz.

The latest simulation run passed.
Earlier debugging runs are retained in the transcript.

## 5. Evidence

- merkle_tree_hashing.png
- merkle_tree_root_output.png

## 6. References

- IACR ePrint 2025/1161, Section 3.5
- CROSS Specification v2.2, Algorithms 11 and 12
- Official CROSS C reference implementation

## 7. Conclusion

TreeRoot is functionally verified for all 18
CROSS parameter sets in RTL simulation.

Integrated synthesis, timing and hardware evaluation
remain subsequent tasks.
