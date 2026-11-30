# P4.1 - CROSS Tree Memory Simulation

## 1. Objective

Implement a reusable synchronous simple dual-port RAM
and a dual-bank memory for the CROSS Seed Tree and
Merkle Tree units.

## 2. Architecture

- HDL: Verilog-2001
- Clock: 50 MHz
- Word width: 32 bits
- Maximum nodes per bank: 1663
- Seed RAM: 13304 x 32 bits
- Merkle RAM: 26608 x 32 bits
- Total logical storage: 1277184 bits
- Ready/valid interface
- Write-priority collision handling

## 3. Verification

| Test | Expected | Status |
|---|---|---|
| Full memory comparisons | 39912/39912 | PASS |
| Invalid addresses | Rejected | PASS |
| Same-bank parallel access | PASS | PASS |
| Independent banks | PASS | PASS |
| Same-address collision | Write priority | PASS |
| Output backpressure | Stable response | PASS |
| Continuous reads | 16 cycles | PASS |
| Reset recovery | PASS | PASS |

## 4. Limitations

Memory reset clears interface state, not stored data.

This module implements storage only. CROSS-specific
tree generation, node indexing, proof generation,
reconstruction and secure zeroization are not yet
implemented.

## 5. Evidence

- results/simulation/tree_memory_simulation.log
- results/evidence/tree_memory/

## 6. References

1. Karl et al., High-Performance FPGA Accelerator
   for the Post-quantum Signature Scheme CROSS,
   IACR ePrint 2025/1161, Sections 3.2 and 3.5,
   Appendix A.3.
   https://eprint.iacr.org/2025/1161

2. CROSS Technical Specification v2.2,
   Algorithms 5, 6, 11 and 12.
   https://www.cross-crypto.com/CROSS_Specification_v2.2.pdf

3. Cyclone IV Device Handbook, Volume 1,
   Chapter 3, Memory Blocks in Cyclone IV Devices.

## 7. Status

PASS - MODEL SIMULATION.
