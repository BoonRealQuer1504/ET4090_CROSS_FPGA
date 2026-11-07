# CROSS Mod127 Synthesis Report

## Hardware and Tools
- Board: Terasic DE2-115
- FPGA: Cyclone IV E EP4CE115F29C7
- Tool: Quartus Prime Lite **18.1.0 Build 625**
- Project: `quartus/arithmetic/cross_mod127`
- Top-level RTL: `cross_mod127` (`rtl/arithmetic/cross_mod127.v`)

## Synthesis Procedure
Run **Processing → Start → Start Analysis & Synthesis**. Inspect **Resource Usage Summary**, **RTL Viewer**, and **Technology Map Viewer (Post-Mapping)**.

## Compilation Result (2026-11-07)
- **Analysis & Synthesis: PASS**
- Errors: **0**
- Warnings: **1** — Warning (18236) about unspecified `NUM_PARALLEL_PROCESSORS`.
- Elapsed synthesis time: **00:00:10**
- Top-level: `cross_mod127`

## Resource Usage — Analysis & Synthesis Estimate

| Resource | Usage |
|---|---:|
| Estimated total logic elements | **25** |
| Total combinational functions | **25** |
| Logic functions with 4 LUT inputs | 1 |
| Logic functions with 3 LUT inputs | 10 |
| Logic functions with ≤ 2 LUT inputs | 14 |
| Logic elements in normal mode | 5 |
| Logic elements in arithmetic mode | **20** |
| Total registers | **0** |
| Input pins (logical) | 14 |
| Output pins (logical) | 7 |
| Total logical I/O pins | **21** |
| Embedded 9-bit multiplier elements | **0** |

Quartus synthesis log reported **46 implemented device resources** after synthesis (14 input pins + 7 output pins + 25 logic cells). The resource report is an estimate before fitting.

## RTL and Technology Mapping
- **RTL Viewer:** first Mersenne fold (`Add0`), second fold (`Add1`), threshold comparison (`LessThan0`), equivalent conditional adjustment (`Add2`) and output MUX.
- **Technology Map Viewer (Post-Mapping):** the arithmetic operations have been transformed into a network of target-device combinational logic cells.
- Arithmetic mode accounts for 20 of 25 estimated logic elements.
- The standalone RTL has **no inferred registers** and **no embedded multiplier elements**.

## Evidence and Limitations
- Evidence: successful Quartus Analysis & Synthesis log, Resource Usage Summary, RTL Viewer, and Technology Map screenshot.
- Timing is assessed in the separate **registered wrapper** `cross_mod127_timing`, not the standalone combinational module.
- Reported wrapper timing for context: **Fmax 149.23 MHz, Setup Slack +13.299 ns at the 50 MHz target**. This must not be misinterpreted as an inherent Fmax of standalone `cross_mod127`.
- No DE2-115 physical hardware demonstration was required for Phase 1.

## Conclusion
**PASS:** `cross_mod127` synthesized without errors, using **25 estimated logic elements, 0 registers and 0 embedded multipliers**.

## Archived Screenshots
- [Resource Usage](../evidence/mod127/resource_usage.png)
- [Rtl Viewer](../evidence/mod127/rtl_viewer.png)
- [Technology Map](../evidence/mod127/technology_map.png)
