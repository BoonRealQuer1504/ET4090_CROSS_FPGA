# CROSS Mod509 Timing Evaluation

## Hardware and Tools
- FPGA: Cyclone IV E EP4CE115F29C7
- Quartus Prime Lite: **18.1.0 Build 625**
- Design: `cross_mod509_timing` (registered measurement wrapper)
- Timing analyzer: Quartus Prime Timing Analyzer / Legacy Timing Analyzer
- Timing model: **Final; Slow 1200 mV, 85 °C**

## Timing Constraints
- Clock: `clk`
- Nominal period: **20.000 ns**
- Target frequency: **50 MHz**
- SDC file: `quartus/arithmetic/cross_mod509_timing/cross_mod509_timing.sdc`
- Expected constraint:

```tcl
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
```

Clock period is documented from the intended project constraint. Confirm it with **Report Clocks** if reproducing this measurement.

## Compilation
- Timing Analyzer generated valid setup and Fmax summary reports.
- **Full Compilation error/warning totals: not supplied for this timing project**; attach Flow Summary / Flow Messages before claiming full-compile PASS.
- The standalone `cross_mod509` synthesis separately reported 0 errors and 1 warning; this is **not** the wrapper compilation report.

## TimeQuest Results (2026-11-07)

| Metric | Measured value |
|---|---:|
| Fmax (`clk`) | **104.01 MHz** |
| Restricted Fmax (`clk`) | **104.01 MHz** |
| Setup Slack (`clk`) | **+10.386 ns** |
| End Point TNS | **0.000 ns** |
| Setup timing at 50 MHz | **PASS** (for reported constrained clock domain) |

Approximate clock period corresponding to reported Fmax: `1000 / 104.01 ≈ 9.61 ns`. **This is not the standalone combinational propagation delay.**

## Evidence
- Screenshot: Timing Analyzer Summary identifies `cross_mod509_timing`, EP4CE115F29C7, and the Final / Slow 1200 mV 85 °C timing model.
- Screenshot: Setup Summary shows `clk`, slack `10.386`, TNS `0.000`.
- Screenshot: Fmax Summary shows `104.01 MHz` for `clk`.

## Limitations and Follow-up
- Results describe the **registered wrapper**, not an inherent Fmax of the combinational reducer.
- External input/output path delays and unconstrained path coverage have **not** been reviewed in the supplied evidence.
- Hold timing and the detailed critical path have **not** been supplied.
- Full Compilation warnings have not been reviewed; no DE2-115 board test has been performed.

## Conclusion
**Setup timing at 50 MHz: PASS for the reported clock domain.** Fmax is **104.01 MHz** under the stated analysis model; complete the warnings/coverage review for a fully audited timing report.

## Archived Screenshots
- [Timing Analyzer Summary](../evidence/mod509/timing_analyzer_summary.png)
- [Setup Summary](../evidence/mod509/setup_summary.png)
- [Fmax Summary](../evidence/mod509/fmax_summary.png)
