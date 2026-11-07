# CROSS Mod7 Timing Evaluation

## Hardware and Tools
- FPGA: Cyclone IV E EP4CE115F29C7
- Quartus Prime Lite: **18.1.0 Build 625**
- Design: **`cross_mod7_timing`** (registered timing wrapper)
- Timing analyzer: Quartus Prime Timing Analyzer / Legacy Timing Analyzer
- Timing model: **Final; Slow 1200 mV, 85 °C**

## Timing Constraints
- Clock: `clk`
- Period: **20.000 ns**
- Target frequency: **50 MHz**
- SDC: `quartus/arithmetic/cross_mod7_timing/cross_mod7_timing.sdc` (Read SDC status: **OK**)

```tcl
create_clock -name clk -period 20.000 [get_ports {clk}]
derive_clock_uncertainty
```

## Compilation
- Standalone `cross_mod7`: Analysis & Synthesis PASS, 0 errors, 1 warning (18236).
- Wrapper `cross_mod7_timing`: Analysis & Synthesis PASS, 0 errors, 1 warning (18236); **16 reported logic cells after synthesis**, 7 logical input pins, 3 logical output pins.
- Full Compilation warnings: **not supplied in available evidence**; inspect Flow Summary when archiving.

## TimeQuest Results (2026-11-07)

| Metric | Value |
|---|---:|
| Fmax | **248.63 MHz** |
| Restricted Fmax | **248.63 MHz** |
| Setup Slack | **+15.978 ns** |
| End Point TNS | **0.000 ns** |
| Setup timing at 50 MHz | **PASS** |

Approximate clock period corresponding to reported Fmax is `1000 / 248.63 ≈ 4.02 ns`. This is **not** a directly measured propagation delay of standalone mod7.

## Evidence
- TimeQuest Setup Summary and Fmax Summary screenshots supplied.
- SDC status reported **OK**; multiple `Read at` entries were visible because the constraints had been read more than once.

## Limitations
- Results describe the registered timing wrapper, not standalone combinational mod7.
- External input/output timing, critical-path details and full warning list have not been audited.
- No physical DE2-115 board test yet (planned as an integrated Arithmetic Unit demo at end of Phase 2).

## Conclusion
**PASS:** Constrained register-to-register setup timing at the 50 MHz target. **Reported Fmax: 248.63 MHz**.

## Archived Screenshots
- [Timing Analyzer Summary](../evidence/mod7/timing_analyzer_summary.png)
- [Sdc Read Status](../evidence/mod7/sdc_read_status.png)
- [Setup Summary](../evidence/mod7/setup_summary.png)
- [Fmax Summary](../evidence/mod7/fmax_summary.png)
