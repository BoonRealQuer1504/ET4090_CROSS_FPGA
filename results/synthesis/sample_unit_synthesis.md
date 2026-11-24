# CROSS Sample Unit Synthesis Evaluation

## 1. Hardware and Tools

- FPGA: Cyclone IV E EP4CE115F29C7
- Board target: Terasic DE2-115
- Quartus Prime Lite: 18.1.0 Build 625
- Top-level entity: cross_sample_unit
- Revision: cross_sample_unit_eval
- Evaluation date: 2026-11-24

## 2. Architecture

- SHAKE128/SHAKE256 byte-streaming controller
- Iterative Keccak-f[1600], one round per clock
- 16 x 8-bit FIFO
- Sequential rejection sampler
- Sample Unit control FSM

## 3. Compilation Results

- Analysis and Synthesis: PASS
- Fitter: PASS
- Assembler: PASS
- Full Compilation: PASS
- Errors: 0
- Warnings: 7
- Final Fitter elapsed time: 8 min 36 sec

## 4. Post-Fitter Resource Usage

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Logic Elements | 10426 | 114480 | 9.11% |
| Dedicated Logic Registers | 5034 | 114480 | 4.40% |
| LABs | 920 | 7155 | 12.86% |
| I/O Pins | 94 | 529 | 17.77% |
| M9K Blocks | 1 | 432 | 0.23% |
| Logical Memory Bits | 128 | 3981312 | 0.0032% |
| Embedded Multiplier 9-bit Elements | 0 | 532 | 0% |
| PLLs | 0 | 4 | 0% |

## 5. Synthesis Resource Breakdown

Exclusive resources, excluding child entities:

| Module | Combinational Logic | Registers |
|---|---:|---:|
| Sample Unit Controller | 38 | 60 |
| FIFO | 44 | 39 |
| Rejection Sampler | 190 | 70 |
| SHAKE Controller | 4904 | 1658 |
| Keccak-f1600 Controller | 1609 | 3207 |
| Keccak Round | 3539 | 0 |
| Total | 10324 | 5034 |

The standalone synthesis Flow Summary reported
10394 estimated logic elements.

The final fitted design uses 10426 logic elements.
The synthesis hierarchy counts and fitted LE counts
describe different resource accounting stages.

## 6. Memory Inference

- Inferred RAM: altsyncram
- Operation mode: DUAL_PORT
- Width: 8 bits
- Depth: 16 words
- Logical storage: 128 bits
- Physical storage: 1 M9K block
- Warning 276020: pass-through logic inserted

## 7. Routing Observations

- Initial routing attempt: unsuccessful
- Initial estimated peak interconnect usage: 92-93%
- Overlapping interconnect resources at termination: 255
- Fitter retried with increased optimization
- Final estimated average interconnect usage: 7%
- Final estimated peak interconnect usage: 87%
- Final routing status: PASS

## 8. Warning Review

- 276020: RAM inference and pass-through logic
- 292013: LogicLock license limitation
- 15714: incomplete I/O assignments
- 169085: 93 of 94 pins lack exact location assignments
- 16684: routing congestion
- 16618: initial routing attempt terminated
- 169177: I/O voltage interface requirements

## 9. Evidence

- results/synthesis/sample_unit/*.rpt
- results/evidence/sample_unit/sample_unit_synthesis.png
- results/evidence/sample_unit/sample_unit_hierarchy.png
- results/evidence/sample_unit/sample_unit_rtl_viewer.png
- results/evidence/sample_unit/sample_unit_fitter.png

## 10. Limitations

- This is a standalone Sample Unit evaluation.
- Pin assignments are incomplete.
- The evaluation SOF must not be programmed onto the board.
- No physical Sample Unit test has been performed.
- Routing congestion requires monitoring during integration.
- Critical path endpoints require further examination.
- Full CROSS specification compatibility remains pending.

## 11. Conclusion

P3.EVAL.1: PASS.
P3.EVAL.2 fitting: PASS.
