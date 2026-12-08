# P5.4.9 CROSS Full Sign integrated evaluation

Status: PASS
C reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb
18 profiles, 36 byte-exact Sign transactions.
Device: EP4CE115F29C7; target clock: 50 MHz.
Virtual-pin evaluation; physical SRAM, board I/O and secure RNG are outside this checkpoint.

## Resource utilization

- Total logic elements: 42,407 / 114,480 ( 37 % )
- Total registers: 20093
- Total memory bits: 1,495,330 / 3,981,312 ( 38 % )
- M9Ks: 211 / 432 ( 49 % )
- Embedded Multiplier 9-bit elements: 8 / 532 ( 2 % )

## Timing

- Minimum Fmax: 51.26 MHz
- Unconstrained paths notice: True
- Worst setup slack: 0.492 ns
- Worst hold slack: 0.141 ns
- Worst recovery slack: 9.253 ns
- Worst removal slack: 2.808 ns
- Worst minimum pulse width slack: 9.196 ns

## Regression totals

- cases: 36
- profiles: 18
- input_bytes: 7362
- signature_bytes: 1094010
- cycles: 854801034
- scratch_reads: 9315504
- scratch_writes: 9709344
- output_stalls: 1037415
- memory_stalls: 616854

## Per-profile latency at target 50 MHz (logical scratch model)

| Profile | Case 0 cycles | Case 1 cycles | Average latency (ms) |
|---:|---:|---:|---:|
| 0 | 5598299 | 5599045 | 111.973 |
| 1 | 9183990 | 9184688 | 183.687 |
| 2 | 18571478 | 18572218 | 371.437 |
| 3 | 17113006 | 17114111 | 342.271 |
| 4 | 27605127 | 27606238 | 552.114 |
| 5 | 41604164 | 41605000 | 832.092 |
| 6 | 39416118 | 39416840 | 788.330 |
| 7 | 63046136 | 63047178 | 1260.933 |
| 8 | 102253918 | 102253864 | 2045.078 |
| 9 | 2167760 | 2168646 | 43.364 |
| 10 | 3846800 | 3847490 | 76.943 |
| 11 | 7636058 | 7637000 | 152.731 |
| 12 | 6329806 | 6330628 | 126.604 |
| 13 | 7708534 | 7709228 | 154.178 |
| 14 | 14618564 | 14619588 | 292.382 |
| 15 | 13915188 | 13915990 | 278.312 |
| 16 | 16745656 | 16746476 | 334.921 |
| 17 | 30032824 | 30033380 | 600.662 |

Latency is estimated from RTL cycle counts, not measured on the physical FPGA.

## Review

- All checked internal timing and resource gates passed.
