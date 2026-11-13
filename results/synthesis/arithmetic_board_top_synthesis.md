# CROSS Arithmetic Board Top — Synthesis and Fitter Report

## Hardware and Tools
- Board: Terasic DE2-115
- FPGA: Cyclone IV E **EP4CE115F29C7**
- Quartus Prime Lite: **18.1.0 Build 625**, 2018-09-12
- Top-level/revision: `cross_arithmetic_board_top`
- Compilation completion: **2026-11-13 05:57:56** (time displayed by Quartus)
- Source hierarchy: `cross_arithmetic_board_top` -> `cross_arithmetic_unit` -> mod7, mod127, mod509

## Compilation
- **Full Compilation: SUCCESS**
- Full Compilation errors: **0**
- Full Compilation warnings: **32** (some require review; see below)
- Analysis & Synthesis: **SUCCESS**, 0 errors, 26 warnings
- Fitter: **SUCCESS**, 0 errors, 4 warnings
- Assembler: **SUCCESS**, 0 errors, 1 warning
- Source inferencing: 9 x 9 unsigned `lpm_mult`, 18-bit product.
- Pre-Fitter synthesis message: 234 logic cells, 1 DSP element.
- **Use post-Fitter Flow Summary (below) for final implemented resource counts.**

## Fitter Resource Usage
| Resource | Post-fit usage | Capacity |
|---|---:|---:|
| Total logic elements | **218** | 114,480 (<1%) |
| Combinational-only LEs | 192 | — |
| Register-only LEs | 6 | — |
| Combinational + register LEs | 20 | — |
| Total registers | **26** | 117,053 (<1%) |
| Device I/O pins | **71** | 529 (13%) |
| Embedded multiplier 9-bit elements | **1** | 532 (<1%) |
| Memory bits | **0** | 3,981,312 |
| PLLs | **0** | 4 |

## Physical Pinout Verification
- All **71** physical signal-to-pin locations in the supplied Quartus pinout report were compared against `DE2_115_User_manual.pdf` Tables 4-1 through 4-5. **71/71 locations match**.
- `CLOCK_50` = Y2, **3.3-V LVTTL**, Bank 2.
- SW/KEY and some HEX connections are specified as **depending on JP7** in the Terasic manual; the QSF assumes **2.5 V** for them.
- JP7 controls FPGA VCCIO Banks 5 and 6, default 2.5 V **with JP7 shorting pins 5–6** (Terasic manual Section 4.7, Table 4-8).
- **User confirmed physical jumper positions: JP7=2.5 V and JP6=3.3 V**, with board photos stored under evidence.
- Complete supporting pinout: [Quartus pinout report](../evidence/arithmetic_board_top/quartus_pinout.txt) — this file is **report-only**, not a QSF input.

## Warnings Requiring Classification
1. **15714** — Some pins have incomplete I/O assignments. Inspect `Fitter -> I/O Assignment Warnings` to find individual pins/reasons (e.g. missing explicit drive strength/slew rate). Do not assume it means a missing Location assignment.
2. **169177** — One pin has 3.3/3.0/2.5-V interface requirements: `CLOCK_50` at Y2, 3.3-V LVTTL. The official board manual maps this oscillator to 3.3 V Bank 2. Do **not** change I/O standard arbitrarily; review AN 447/interface requirements and the physical board.
3. **13024/13410** — Constant output pins (e.g. LEDR[10:17], LEDG[3:8], several HEX2 segments) are expected due to unused output bits and bounded display range.
4. **21074/15610** — Inputs `SW[13:17]` and `KEY[2]` not used by logical cone; expected for this demo design.
5. **18236** — Processor count unspecified: tool setup warning, not a functional design fault.
6. **292013** — LogicLock licence feature warning: no LogicLock feature is required for the demonstrated design.

## Evidence
- [Quartus Flow Summary screenshot](../evidence/arithmetic_board_top/flow_summary.png)
- [Fitter resource usage screenshot](../evidence/arithmetic_board_top/resource_usage.png)
- [Quartus pinout report](../evidence/arithmetic_board_top/quartus_pinout.txt)

## I/O Rules Review and Physical Follow-up
- Fitter **I/O Rules Summary: 30 total; 12 Passed, 0 Failed, 0 Unchecked, 18 Inapplicable** (reported by user screenshot).
- Warning `15714` (incomplete I/O assignments) remains a documented warning; I/O Rules 0 Fail does not prove all external electrical/timing assumptions.
- **FPGA JTAG programming completed successfully (100%).** Physical arithmetic functional tests: **15/15 PASS** (user observed).
- [JTAG proof](../evidence/arithmetic_board_top/quartus_programmer_100_success.png) · [Hardware test matrix](../hardware/p2_hw_test_results.md).

## Conclusion and Limitations
- **Synthesis/Fitter/Assembler PASS.** Fits selected Cyclone IV E; the physical Phase 2 subsystem demo achieved JTAG + directed functional PASS.
- The warnings and external I/O timing coverage remain documented in [Timing](../timing/arithmetic_board_top_timing.md).

