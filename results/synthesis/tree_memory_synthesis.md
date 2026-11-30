# P4.1 - Tree Memory Synthesis and Timing

## 1. Target

- Board: Terasic DE2-115
- FPGA: EP4CE115F29C7
- Quartus Prime Lite 18.1
- Clock target: 50 MHz

## 2. Resource Utilization

| Resource | Available | Measured |
|---|---:|---:|
| Logic elements | 114480 | PENDING |
| Registers | - | PENDING |
| M9K blocks | 432 | PENDING |
| Logical RAM bits | - | PENDING |
| Embedded multipliers | - | PENDING |

## 3. Timing Results

| Metric | Measured |
|---|---|
| Fmax | PENDING |
| Worst-case setup slack | PENDING |
| Worst-case hold slack | PENDING |
| Compilation errors | PENDING |
| Compilation warnings | PENDING |

## 4. Analytical Estimate

Seed memory:

- 1663 nodes
- 32 bytes per node
- 13304 words
- Estimated 52 M9K blocks

Merkle memory:

- 1663 nodes
- 64 bytes per node
- 26608 words
- Estimated 104 M9K blocks

Total estimated usage: 156 M9K blocks.

Actual physical memory mapping must be confirmed
using Quartus Fitter reports.

## 5. Evaluation Scope

Standalone evaluation only.

The project has no complete DE2-115 board pin mapping.
The evaluation SOF must not be programmed onto the board.

Timing conclusions apply to constrained paths only.

## 6. Status

PENDING QUARTUS COMPILATION.
