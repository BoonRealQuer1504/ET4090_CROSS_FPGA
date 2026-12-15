# P7.8 software closeout

Software evidence: PASS
P7 hardware: PENDING_HARDWARE
SPARK inner proof: NOT_EXECUTED

## Historical P6 R01 evidence (not rerun)

- Compatible cases: 10/10; full corpus: 10/36; profiles: 5/18.
- Distinct case/operation pairs: 40; successful rows including repeats: 52.
- Historical PASS markers do not imply a captured process exit or prove programming identity.
- Archived SOF SHA-256: `b80a1a4c4d301efe514f7a12af0c001e44fef2b33f183e3b3f6ac84f85821d08`; local archived file: MATCH.
- Host latency anomalies >120 s: 1; retained in JSON.
- Controller fault simulation: 12/12, mock core; not physical fault injection.

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| le | 56681 | 114480 | 49.51% |
| registers | 24765 | 117053 | 21.16% |
| memory_bits | 1789341 | 3981312 | 44.94% |
| m9k | 268 | 432 | 62.04% |
| mult9 | 25 | 532 | 4.70% |

Minimum reported clk Fmax: 52.74 MHz; operating clock 50 MHz. Not physical timing sign-off.

## Representative historical measurements

| Case | Profile | KeyGen ms | Sign ms | Verify ms | Host total ms | Signature B |
|---|---|---:|---:|---:|---:|---:|
| 2 | 1 | 0.271220 | 122.010700 | 45.016160 | 62032 | 13152 |
| 3 | 1 | 0.271400 | 122.073520 | 45.023380 | 62651 | 13152 |
| 4 | 2 | 0.271220 | 243.571100 | 77.137040 | 57873 | 12432 |
| 5 | 2 | 0.271140 | 243.632840 | 77.141660 | 58094 | 12432 |
| 18 | 9 | 0.117780 | 34.839500 | 22.908320 | 55244 | 11980 |
| 19 | 9 | 0.117840 | 34.899740 | 22.914680 | 56391 | 11980 |
| 20 | 10 | 0.117700 | 61.467520 | 31.393600 | 43151 | 9120 |
| 21 | 10 | 0.117880 | 61.531200 | 31.395820 | 43616 | 9120 |
| 22 | 11 | 0.117760 | 120.314920 | 56.331200 | 42519 | 8960 |
| 23 | 11 | 0.117760 | 120.375600 | 56.338580 | 42723 | 8960 |

One representative row per operation; CSV preserves source log. No averaging or new hardware measurement.

Quartus report decoding (raw source hashes retained in JSON): cross_p6_board_top.fit.rpt: latin-1, cross_p6_board_top.sta.rpt: utf-8-sig.

## P7 software evidence

- P7.6: 13/13 groups; 149 numbered markers (overlapping coverage), two application demos.
- P7.7: 14/14 self-test; 8/8 outer demo. Mock only; publicly forgeable.
- File digest and outer envelope are application protocols, not standardized CROSS prehash modes.

## SPARK analytical overhead (not measured)

- Synthetic 822 B report + 63 B header + 11980 B signature = 12865 B; added 12043 B.
- Ideal incremental serialization: 0.96344 ms at 100 Mbps, 96.344 ms at 1 Mbps; excludes network framing/challenge/JTAG.
- Outer freshness does not establish inner proof freshness or full post-quantum SPARK security.

## Open work

- HW01–HW10 from P7.6, plus real SPARK outer FPGA and independent inner-proof verification.
- P6.10 logic schematic, SRAM/CDC physical sign-off, full 18-profile board coverage.
- C-reference arbitrary-input interoperability, production key protection and replay persistence.
- Independent paper comparison requires source/platform-specific review; no cross-device speedup claimed.
- Audit validates archived evidence and specified tracked paths; not an independent certification.
