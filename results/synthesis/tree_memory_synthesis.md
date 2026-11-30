# P4.1 - CROSS Tree Memory Synthesis and Timing

## 1. Target Platform

- FPGA: Cyclone IV E EP4CE115F29C7
- Board: Terasic DE2-115
- Quartus Prime Lite 18.1
- Target clock: 50 MHz
- HDL: Verilog-2001

## 2. Resource Utilization

| Resource | Used | Available |
|---|---:|---:|
| Logic elements | 198 | 114480 |
| Registers (excluding RAM/DSP) | 7 | - |
| LABs | 18 | 7155 |
| M9K blocks | 168 | 432 |
| Logical RAM bits | 1277184 | - |
| Embedded multiplier 9-bit elements | 0 | 532 |
| I/O pins | 106 | 529 |

## 3. RAM Architecture

| Bank | Depth | Width | Logical bits |
|---|---:|---:|---:|
| Seed RAM | 13304 | 32 | 425728 |
| Merkle RAM | 26608 | 32 | 851456 |

Both memories were inferred as M9K Simple Dual Port
RAM using ALTSYNCRAM.

Estimated M9K blocks: 156.
Actual M9K blocks: 168.
Memory block utilization: 38.89%.
Remaining M9K blocks: 264.

## 4. Timing Results

| Operating corner | Setup (ns) | Hold (ns) | Pulse width slack (ns) |
|---|---:|---:|---:|
| Slow 1200mV 85C | 12.686 | 0.402 | 9.548 |
| Slow 1200mV 0C | 13.316 | 0.353 | 9.556 |
| Fast 1200mV 0C | 16.040 | 0.181 | 9.199 |

- Fmax at Slow 85C: 136.72 MHz
- Restricted Fmax: 136.72 MHz
- Worst-case setup slack: +12.686 ns
- Worst-case hold slack: +0.181 ns
- Worst-case pulse width slack: +9.199 ns
- Target clock: 50 MHz

## 5. Functional Verification

- Full memory comparisons: 39912/39912 PASS
- Invalid address protection: PASS
- Independent banks: PASS
- Parallel read/write: PASS
- Write-priority collision handling: PASS
- Backpressure: PASS
- Continuous reads: PASS
- Reset recovery: PASS
- Simulation time: 3194231 ns

## 6. Warning Assessment

- Missing pin assignments: expected for standalone evaluation.
- RAM read-during-write ambiguity: prevented by arbitration.
- LogicLock: not required.
- External I/O timing is not fully constrained.

## 7. Evaluation Scope

This is a standalone RTL and post-fit timing evaluation.
No physical board programming was performed.

Full-system timing, hardware validation and secure memory
zeroization remain outside the scope of this evaluation.

## 8. Conclusion

Full Compilation: SUCCESSFUL.

Both memory banks map to embedded M9K resources.
All tested functional requirements and constrained timing
requirements at 50 MHz are satisfied.

P4.1 STATUS: TECHNICAL PASS.
