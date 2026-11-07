# CROSS Mod509 Synthesis Report

## Hardware and Tools
- Board: Terasic DE2-115
- Target FPGA: Cyclone IV E EP4CE115F29C7
- Tool: Quartus Prime Lite **18.1.0 Build 625**
- Project: `quartus/arithmetic/cross_mod509`
- Top-level RTL: `cross_mod509` (`rtl/arithmetic/cross_mod509.v`)

## Synthesis Procedure
Run **Processing → Start → Start Analysis & Synthesis**. Inspect **Compilation Report → Analysis & Synthesis → Resource Usage Summary**, **RTL Viewer**, and **Technology Map Viewer (Post-Mapping)**.

## Compilation Result (2026-11-07)
- **Analysis & Synthesis: PASS**
- Errors: **0**
- Warnings: **1** — Warning (18236), `NUM_PARALLEL_PROCESSORS` not explicitly set; not a logic/functionality failure.
- Elapsed synthesis time: **00:00:09**
- Top-level entity: `cross_mod509`

## Resource Usage — Analysis & Synthesis Estimate

| Resource | Usage |
|---|---:|
| Estimated total logic elements | **46** |
| Total combinational functions | **46** |
| Logic functions with 4 LUT inputs | 3 |
| Logic functions with 3 LUT inputs | 23 |
| Logic functions with ≤ 2 LUT inputs | 20 |
| Logic elements in normal mode | 10 |
| Logic elements in arithmetic mode | **36** |
| Total registers | **0** |
| Input pins (logical) | 18 |
| Output pins (logical) | 9 |
| Total logical I/O pins | **27** |
| Embedded 9-bit multiplier elements | **Not visible in supplied summary** |

Quartus log reported **73 implemented device resources** after synthesis (= 18 input pins + 9 output pins + 46 logic cells). These are **pre-Fitter estimates**; final utilization can differ.

## RTL and Technology Mapping
- **RTL Viewer:** addition/shift-based reduction stages, final comparison and conditional output selection. Subtraction may be transformed into equivalent addition with a constant.
- **Technology Map Viewer (Post-Mapping):** operations mapped to a network of device logic elements; the screenshot shows the mapped logic network, not the original Verilog operators.
- **Arithmetic mode:** 36 of 46 estimated logic elements, consistent with an arithmetic-heavy shift-and-add design.
- The RTL was written without `*` or `%` operators; **confirm the multiplier count explicitly in the full Resource Usage Summary before recording it as 0**.

## Evidence and Limitations
- Evidence supplied: synthesis log, Resource Usage Summary screenshot, RTL Viewer screenshot, Technology Map screenshot.
- **0 inferred registers** in the standalone core is expected: it has no clock.
- No Fmax can be attributed to the standalone combinational module from this synthesis report. Timing is evaluated separately using `cross_mod509_timing` with registers.
- No board programming or physical I/O validation has been performed.

## Conclusion
**PASS:** `cross_mod509` synthesized without errors on EP4CE115F29C7, using **46 estimated logic elements** and **0 registers**.

## Archived Screenshots
- [Resource Usage](../evidence/mod509/resource_usage.png)
- [Rtl Viewer](../evidence/mod509/rtl_viewer.png)
- [Technology Map](../evidence/mod509/technology_map.png)
