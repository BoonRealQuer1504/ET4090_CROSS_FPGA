# CROSS Mod7 Synthesis Report

## Hardware and Tools
- Board: Terasic DE2-115
- Target FPGA: Cyclone IV E EP4CE115F29C7
- Tool: Quartus Prime Lite **18.1.0 Build 625**
- Project: `quartus/arithmetic/cross_mod7`
- Top-level RTL: `cross_mod7` (`rtl/arithmetic/cross_mod7.v`)

## Synthesis Procedure
In Quartus, run **Processing → Start → Start Analysis & Synthesis**, then inspect **Resource Usage Summary**, **RTL Viewer**, and **Technology Map Viewer (Post-Mapping)**.

## Compilation Result (2026-11-07)
- **Analysis & Synthesis: PASS**
- Errors: **0**
- Warnings: **1** — Warning (18236) about unspecified `NUM_PARALLEL_PROCESSORS`.
- Top-level: `cross_mod7`
- Synthesis elapsed time: **00:00:10**

## Resource Usage — Analysis & Synthesis Estimate

| Resource | Usage |
|---|---:|
| Estimated total logic elements | **10** |
| Total combinational functions | **10** |
| Logic functions with 4 LUT inputs | 3 |
| Logic functions with 3 LUT inputs | 3 |
| Logic functions with ≤ 2 LUT inputs | 4 |
| Logic elements in normal mode | 4 |
| Logic elements in arithmetic mode | **6** |
| Total registers | **0** |
| Input pins (logical) | 6 |
| Output pins (logical) | 3 |
| Total logical I/O pins | **9** |
| Embedded 9-bit multiplier elements | **0** |

Quartus synthesis log reported **19 implemented device resources** (6 input pins + 3 output pins + 10 logic cells). Final Fitter utilization can differ.

## RTL and Technology Mapping
- **RTL Viewer:** first fold (`Add0`), second fold (`Add1`), conditional adjustment (`LessThan0` / `Add2`) and final MUX.
- **Technology Map Viewer:** mapped logic uses combinational logic cells (`LOGIC_CELL_COMB`), consistent with the resource report.
- **0 registers** is expected because standalone `cross_mod7` is purely combinational.

## Comparison with Mod127

| Metric | Mod7 | Mod127 |
|---|---:|---:|
| Estimated logic elements | **10** | **25** |
| Arithmetic-mode logic elements | 6 | 20 |
| Registers | 0 | 0 |
| Embedded multiplier elements | 0 | 0 |

The mod7 reducer is smaller than mod127 for the tested RTL and Cyclone IV E synthesis configuration; comparisons are not portable to LUT counts reported for another FPGA family.

## Evidence and Limitations
- Evidence: Quartus synthesis log, Resource Usage Summary, RTL Viewer screenshot and Technology Map screenshot.
- No Fmax is assigned to the standalone combinational RTL; timing is evaluated separately using `cross_mod7_timing`.
- This synthesis report does not claim physical DE2-115 hardware verification.

## Conclusion
**PASS:** `cross_mod7` synthesizes successfully with **10 estimated logic elements, 0 registers and 0 DSP/multiplier elements**.

## Archived Screenshots
- [Resource Usage](../evidence/mod7/resource_usage.png)
- [Rtl Viewer](../evidence/mod7/rtl_viewer.png)
- [Technology Map](../evidence/mod7/technology_map.png)
