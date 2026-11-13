# CROSS FPGA — P2.HW Physical Hardware Demo Closure

## Objective
Validate the **scalar Arithmetic Unit** (ADD/SUB/MUL modulo 7, 127 and 509) on a **physical Terasic DE2-115**. This hardware demonstration is a **Phase 2 subsystem check**, not the complete CROSS KeyGen/Sign/Verify accelerator.

## Hardware and Tools
- Date: 2026-11-13.
- Board: Terasic DE2-115; FPGA Cyclone IV E `EP4CE115F29C7`.
- RTL: Verilog-2001, `cross_arithmetic_board_top` and `cross_arithmetic_unit`.
- Toolchain: Quartus Prime Lite 18.1.0 Build 625; ModelSim Intel FPGA Starter Edition 10.5b.
- Programming: USB-Blaster (on-board), JTAG; SW19 in RUN position, `cross_arithmetic_board_top.sof`.

## Verification Summary
| Check | Reported result | Status |
|---|---|---|
| Board-top ModelSim | 13 checks, 0 errors; stop at 6311 ns | **PASS** |
| Quartus full compilation | 0 errors, 32 warnings | **PASS (warnings documented)** |
| Fitter and Assembler | Completed successfully | **PASS** |
| FPGA pin-location mapping | 71 physical pins in QSF and final fitter summary | **PASS** |
| I/O Rules Summary | 12 Pass, 0 Fail, 18 Inapplicable; total 30 | **PASS** |
| JP7 / JP6 | User confirmed JP7 2.5 V and JP6 3.3 V on real board | **PASS — observed** |
| SW19 | User photo and confirmation indicate RUN | **PASS — observed** |
| USB-Blaster detection | Hardware Setup: USB-Blaster / Local / USB-0 | **PASS** |
| FPGA JTAG programming | Quartus Programmer **100% (Successful)** | **PASS** |
| Directed functional tests | **15/15 PASS** (reported by user) | **PASS** |
| Fully constrained external I/O timing | Not established by current SDC | **OPEN LIMITATION** |

## Physical Test Detail
See [15-test hardware matrix](p2_hw_test_results.md). It covers 12 valid arithmetic cases in 3 fields and 3 invalid-input/control cases.

## Implemented Resources
- **218 logic elements** of 114,480 (<1%); **26 registers**.
- **71 device I/O pins** of 529; **1 embedded multiplier 9-bit element**; no memory bits or PLLs.
- Clock target: **50 MHz** (`CLOCK_50`, SDC 20.000 ns).
- Clocked setup slack (Slow 85°C): **+16.586 ns**; worst measured hold slack across listed corners **+0.190 ns**.
- Fmax summary: **292.91 MHz**, restricted Fmax **250.00 MHz** (tool outputs, not hardware frequency measurements).
- Related details: [Synthesis and Fitter](../synthesis/arithmetic_board_top_synthesis.md) and [Timing](../timing/arithmetic_board_top_timing.md).

## Remaining Warnings and Boundaries
1. Quartus Full Compilation ended 0 errors, **32 warnings**. Examples: constant outputs, unused inputs, incomplete I/O assignment caution (`15714`), external interface caution on `CLOCK_50` (`169177`). I/O Rules reported **0 failed rules**, but that does not automatically resolve every warning's engineering meaning.
2. TimeQuest reported **16 unconstrained input ports (180 paths)** and **31 unconstrained output ports (941 paths)**. Setup and hold have been verified for the paths analyzed by the current clock constraint, **not all external I/O paths**.
3. The user reported 15 successful directed board tests; photographs support physical activity, but they are not machine-logged captures of every A/B/opcode configuration.
4. The USB-Blaster legacy driver `usbblstr.sys` was blocked by Windows Memory Integrity / HVCI (Code 39). CodeIntegrity Event 3111 identified the conflict. The user temporarily disabled Memory Integrity to get the USB-Blaster detected and program FPGA; **re-enable Memory Integrity after board work**. This may once more prevent use of this older driver until a compatible replacement is installed.
5. JTAG `.sof` programming configures volatile FPGA memory and is not a permanent flash image.

## Physical Evidence
- [Quartus programmer successful screenshot](../evidence/arithmetic_board_top/quartus_programmer_100_success.png).
- [Board test photograph A](../evidence/arithmetic_board_top/board_hardware_test_01.jpg); [board test photograph B](../evidence/arithmetic_board_top/board_hardware_test_02.jpg).
- [JP6/JP7 photograph](../evidence/arithmetic_board_top/jp6_jp7_voltage_setup.jpg).
- [Flow Summary](../evidence/arithmetic_board_top/flow_summary.png), [resource usage](../evidence/arithmetic_board_top/resource_usage.png), [setup](../evidence/arithmetic_board_top/setup_summary.png), [Fmax](../evidence/arithmetic_board_top/fmax_summary.png), [pinout](../evidence/arithmetic_board_top/quartus_pinout.txt).

## Decision
**P2.HW demo closed with PASS for JTAG configuration + 15/15 user-observed directed hardware tests.** Not a claim of complete CROSS implementation, exhaustive FPGA functional verification, or full external I/O timing closure.

## Next Phase Recommendation
- Archive these `results/` Markdown reports and photos in GitHub, without versioning temporary Quartus `db/` or `.sof` if ignored.
- Start **P3.1 Keccak-f[1600] specification and architecture**, with a 1600-bit state, five round steps (theta, rho, pi, chi, iota), and 24 rounds. Aim for a Verilog-2001 iterative baseline, one round per clock cycle, then independent reference-vector verification.
- Follow with SHAKE128/SHAKE256, sampling, and Sample Unit; only then propose another small DE2-115 hardware demo.

## References
- `DE2_115_User_manual.pdf`, board I/O, pin tables and jumper section.
- `cyclone4-handbook[1].pdf`, Cyclone IV E implementation and electrical/timing reference.
- `2025-1161.pdf`, CROSS accelerator research paper.
