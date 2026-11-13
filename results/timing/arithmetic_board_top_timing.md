# CROSS Arithmetic Board Top — Timing Evaluation

## Hardware and Tools
- FPGA: Cyclone IV E **EP4CE115F29C7**, Terasic DE2-115
- Quartus Prime Lite **18.1.0 Build 625**
- Design: `cross_arithmetic_board_top` (post-fitting **real board top**, not the earlier ALU timing wrapper)
- Timing analyzer: Quartus Prime Timing Analyzer

## Timing Constraints
- Primary clock: `CLOCK_50`, input pin **Y2**.
- SDC file: `cross_arithmetic_board_top.sdc` — read during compilation.
- Clock period: **20.000 ns**.
- Nominal target frequency: **50 MHz**.
- Clock uncertainty: `derive_clock_uncertainty` executed.

## Compilation
- **Full Compilation: PASS**, 0 errors, 32 warnings (including timing/I/O items requiring review).
- Timing Analyzer: **SUCCESS**, 0 errors, 1 warning in its own stage.
- Slow 1200mV 85°C, Slow 1200mV 0°C and Fast 1200mV 0°C analyzed.

## TimeQuest Results
| Metric | Reported result |
|---|---:|
| Fmax | **292.91 MHz** |
| Restricted Fmax | **250.00 MHz** |
| Worst-case setup slack (Slow 85°C) | **+16.586 ns** |
| Worst-case setup slack (Slow 0°C) | +16.796 ns |
| Worst-case setup slack (Fast 0°C) | +18.272 ns |
| Worst-case hold slack (Slow 85°C) | +0.431 ns |
| Worst-case hold slack (Slow 0°C) | +0.399 ns |
| Worst-case hold slack (Fast 0°C) | **+0.190 ns** |
| Endpoint TNS (setup summary) | **0.000 ns** |
| Worst-case minimum pulse-width slack | +9.243 ns (Fast 0°C) |
| Setup timing for the analyzed 50-MHz clocked paths | **PASS** |

## Interpretation
- The reported setup/hold slacks are positive for the **timing paths analyzed and constrained by the current SDC**.
- `Fmax` and `Restricted Fmax` are distinct: the restricted value is the applicable limit reported by Quartus; neither is an experimental board frequency measurement.
- Two 2-register synchronizer chains were detected; Quartus did **not** calculate MTBF (no synchronizers specified for MTBF analysis).

## Timing Coverage / Unresolved Items
- Quartus explicitly stated: `Design is not fully constrained for setup requirements` and `Design is not fully constrained for hold requirements` (332102).
- Current SDC sets primary clock only. There are no complete constraints for asynchronous/manual SW and KEY inputs or for output display paths (LEDR/LEDG/HEX); the I/O paths need explicit classification and documentation. Do **not** misrepresent the current reports as complete I/O timing closure.
- Use TimeQuest Reports -> Unconstrained Paths / Report Unconstrained Paths; identify classes that are intentionally asynchronous, and select appropriate constraints or documented exceptions only when justified. Do not mask paths with blanket false-paths merely to clear warnings.
- The I/O warnings in the Fitter and 3.3-V LVTTL requirement for CLOCK_50 remain documented engineering considerations after the successful physical demo; the demo does not, by itself, establish complete electrical/timing compliance.

## Timing Coverage Snapshot (from user TimeQuest screenshot)
| Coverage property | Setup | Hold |
|---|---:|---:|
| Illegal clocks | 0 | 0 |
| Unconstrained clocks | 0 | 0 |
| Unconstrained input ports | 16 | 16 |
| Unconstrained input port paths | 180 | 180 |
| Unconstrained output ports | 31 | 31 |
| Unconstrained output port paths | 941 | 941 |

These values reflect missing complete external I/O timing requirements, not 1121 failed logic operations. This hardware demo exercises human-operated inputs and displays; the board success does **not** remove the need to document and eventually classify these timing paths.

## Evidence
- [Setup Summary screenshot](../evidence/arithmetic_board_top/setup_summary.png)
- [Fmax Summary screenshot](../evidence/arithmetic_board_top/fmax_summary.png)
- [Full Compilation screenshot](../evidence/arithmetic_board_top/flow_summary.png)

## Status
- **Clocked core logic at 50 MHz: PASS (within reported path coverage).**
- **Complete board I/O timing closure: NOT CLAIMED / OPEN LIMITATION.**
- **Physical board JTAG programming and 15 directed tests: PASS**, documented independently in [hardware closure](../hardware/p2_hardware_demo.md).

