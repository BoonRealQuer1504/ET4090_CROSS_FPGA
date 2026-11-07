# CROSS Arithmetic Unit — Synthesis Report

## Hardware and Tools
- FPGA target: **Terasic DE2-115 — Cyclone IV E EP4CE115F29C7**.
- Synthesis tool: **Quartus Prime Lite 18.1.0 Build 625** (project toolchain).
- Top-level: `cross_arithmetic_unit` (combinational RTL).
- Source files: `cross_arithmetic_unit.v` plus `cross_mod7.v`, `cross_mod127.v`, `cross_mod509.v`.
- Source location: `rtl/arithmetic/`.
- Project: `quartus/arithmetic/cross_arithmetic_unit/`.
- Evidence supplied: **2026-11-07**.

## Architecture
- Three supported fields: **F7, F127, F509**.
- Operations: modular addition, subtraction and multiplication.
- Shared operation selector, modulus selector, validity check, and three standalone reduction submodules.
- The RTL contains `a * b`, so **an embedded-multiplier implementation is possible**; the supplied cropped resource screenshot does not show its DSP line.

## Analysis & Synthesis Resource Usage (from supplied screenshot)
| Metric | Value |
|---|---:|
| Estimated Total Logic Elements | **191** |
| Total combinational functions | **191** |
| LUT functions with 4 inputs | 76 |
| LUT functions with 3 inputs | 65 |
| LUT functions with ≤2 inputs | 50 |
| Logic Elements in normal mode | **100** |
| Logic Elements in arithmetic mode | **91** |
| Total registers | **0** |
| Dedicated logic registers | 0 |
| Embedded multiplier elements / DSPs | **Not visible in supplied screenshot — do not assume 0** |
| Embedded memory usage | **Not visible in supplied screenshot** |

Check: `76+65+50=191`, and `100+91=191`.

## Netlist Review
- **RTL Viewer:** provided image shows the scalar ALU control selectors, arithmetic paths, `valid` output logic, and instances of `cross_mod7`, `cross_mod127` and `cross_mod509`.
- **Technology Map Viewer (Post-Mapping):** provided image shows a much larger mapped logic network with connected combinational logic cells and additional implementation structures; individual atom properties are not readable at this image scale.
- **No sequential registers** reported for the standalone combinational ALU, as expected.

## Synthesis Status / Scope
- **Mapped netlist and resource data obtained; no synthesis error shown in the provided evidence.**
- **Exact Quartus Analysis & Synthesis error/warning totals for `cross_arithmetic_unit`: not included in the current evidence.** Confirm them from Compilation Report / Messages if an audited `0 errors` status is required.
- **191 LEs** is an *estimated Analysis & Synthesis count*, not final post-Fitter LE utilization.

## Evidence
- [Analysis & Synthesis Resource Usage Summary](../evidence/arithmetic_unit/resource_usage.png)
- [RTL Viewer](../evidence/arithmetic_unit/rtl_viewer.png)
- [Technology Map Viewer — Post-Mapping](../evidence/arithmetic_unit/technology_map.png)

## Limitations and Follow-Up
1. Read and document **Embedded Multiplier 9-bit elements** or relevant DSP line in the complete Quartus Resource Usage Summary; the screenshot cuts off before that row.
2. Save the synthesis errors/warnings summary and inspect warnings.
3. Compare against separate mod7 (10 LEs), mod127 (25 LEs), and mod509 (46 LEs) only as a **qualitative** baseline: counts from separate builds cannot simply be summed to predict integrated ALU resources.
4. Full hardware fit, timing and pin assignment for the physical DE2-115 demonstration are separate milestones.

## Conclusion
**Resource mapping documented: estimated 191 combinational Logic Elements, 0 registers.** Embedded multiplier usage and synthesis warnings require the uncropped full report for a complete audit.
