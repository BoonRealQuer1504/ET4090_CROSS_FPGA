# CROSS Arithmetic Unit — Timing Evaluation

## Hardware and Tools
- FPGA: **Cyclone IV E EP4CE115F29C7** (Terasic DE2-115 target).
- Quartus Prime Lite: **18.1.0 Build 625** (project toolchain).
- Design measured: **`cross_arithmetic_unit_timing`** — registered measurement wrapper.
- Core RTL: `cross_arithmetic_unit` (scalar combinational ALU).
- Project: `quartus/arithmetic/cross_arithmetic_unit_timing/`.
- Evidence supplied: **2026-11-07**.

## Timing Constraints
- Clock name: `clk`.
- Intended SDC: `quartus/arithmetic/cross_arithmetic_unit_timing/cross_arithmetic_unit_timing.sdc`.
- Clock period: **20.000 ns** (50 MHz nominal target, from the documented wrapper setup).
- Intended contents:

```tcl
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
```

The current screenshots contain **Setup** and **Fmax** summaries, not a new `Report Clocks` screenshot. Verify the active clock constraint in TimeQuest when auditing the final project.

## Compilation and Timing Analysis
- Timing Analyzer produced readable setup and Fmax summaries for `clk`.
- **Full Compilation errors/warnings totals were not supplied in the current message**. Do not invent a `0 errors` or warning count; save the Flow Summary and Flow Messages for the full evidence set.
- Timing model and detailed critical path were not shown in the supplied screenshots; record them after checking the timing analyzer.

## Timing Results (from user-provided screenshots)
| Metric | Result |
|---|---:|
| Fmax (`clk`) | **62.04 MHz** |
| Restricted Fmax (`clk`) | **62.04 MHz** |
| Setup Slack (`clk`) | **+3.882 ns** |
| End Point TNS | **0.000 ns** |
| Nominal target frequency | **50 MHz** |
| Approx. minimum period from reported Fmax (`1000/62.04`) | **16.12 ns** |
| Setup constraint at 50 MHz | **PASS for the reported clock domain** |

The positive setup slack and zero endpoint TNS indicate that the **analyzed `clk` register-to-register setup paths** meet the requested 20 ns period. This does not establish unconstrained external I/O timing, hold timing, or physical-board correctness.

## Evidence
- [Timing Analyzer — Setup Summary](../evidence/arithmetic_unit/setup_summary.png)
- [Timing Analyzer — Fmax Summary](../evidence/arithmetic_unit/fmax_summary.png)

## How This Timing Report Was Produced
`arithmetic_unit_timing.md` is a **Markdown record of an analysis you have already run**, not a new synthesis or new hardware test. To recheck numbers in Quartus:

1. Open project **`cross_arithmetic_unit_timing`**.
2. **Tools → Timing Analyzer**.
3. Run **Update Timing Netlist** and **Read SDC File** if the timing session is not initialized.
4. Open **Reports → Slack → Report Setup Summary** and locate `clk`.
5. Open **Reports → Datasheet → Report Fmax Summary** and locate `clk`.
6. For completeness, also inspect **Report Clocks**, **Report Timing (setup)** and **Unconstrained Paths**, and capture **Full Compilation → Flow Summary**.

## Limitations and Follow-Up
- Reported **Fmax belongs to the registered timing wrapper**, not to the standalone combinational ALU as an independent clocked module.
- The timing result is **static timing analysis**, not an observed oscilloscope or DE2-115 hardware measurement.
- A full audit still needs the actual Full Compilation warnings, critical path, and unconstrained-path coverage.
- Board pin assignments, external input/output timing, and the Phase-2 physical hardware demo remain pending.

## Conclusion
**P2.8 setup timing meets the nominal 50 MHz target** on the constrained `clk` domain: **Fmax = 62.04 MHz; Setup Slack = +3.882 ns; Endpoint TNS = 0.000 ns**. Full timing coverage and warning review remain open.
