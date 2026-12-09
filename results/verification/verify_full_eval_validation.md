# P5.5.8 CROSS Full Verify integrated evaluation

Status: PASS

Device: EP4CE115F29C7
Target clock: 50 MHz
C reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb
18 profiles; 56 RTL transactions.
36 valid signatures accepted.
20 altered transactions rejected.
396 transactions verified in the C reference only.
Virtual-pin evaluation; physical scratch memory
and physical board timing are outside this checkpoint.

## Resource utilization

- Total logic elements: 29,950 / 114,480 ( 26 % )
- Total registers: 11948
- Total memory bits: 1,468,409 / 3,981,312 ( 37 % )
- M9Ks: 211 / 432 ( 49 % )
- Embedded Multiplier 9-bit elements: 18 / 532 ( 3 % )

## Timing

- Minimum Fmax: 55.81 MHz
- Unconstrained paths notice: True
- Critical warnings/errors: 0
- Worst setup slack: 2.083 ns
- Worst hold slack: 0.122 ns
- Worst recovery slack: 9.037 ns
- Worst removal slack: 1.306 ns
- Worst minimum pulse width slack: 9.199 ns

## Regression totals

- Transactions: 56
- Accepted: 36
- Rejected: 20
- RTL cycles: 303083954
- Scratch reads: 5726202
- Scratch writes: 5126406
- Memory stalls: 243910

## Per-profile latency at target 50 MHz

| Profile | Case 0 cycles | Case 1 cycles | Average latency (ms) |
|---:|---:|---:|---:|
| 0 | 2650710 | 2650770 | 53.015 |
| 1 | 1973228 | 1973256 | 39.465 |
| 2 | 2472306 | 2472198 | 49.445 |
| 3 | 8108740 | 8109042 | 162.178 |
| 4 | 5614534 | 5615136 | 112.297 |
| 5 | 5821678 | 5821860 | 116.435 |
| 6 | 18796784 | 18796696 | 375.935 |
| 7 | 12373018 | 12373360 | 247.464 |
| 8 | 12516788 | 12514784 | 250.316 |
| 9 | 1477676 | 1477784 | 29.555 |
| 10 | 2078524 | 2078248 | 41.568 |
| 11 | 3868078 | 3868324 | 77.364 |
| 12 | 4352554 | 4352698 | 87.053 |
| 13 | 4603352 | 4603272 | 92.066 |
| 14 | 7679131 | 7679685 | 153.588 |
| 15 | 9906672 | 9906884 | 198.136 |
| 16 | 10300274 | 10300402 | 206.007 |
| 17 | 16306320 | 16305394 | 326.117 |

Latency is estimated from RTL cycle counts.
It is not measured physical FPGA execution time.

## Review

Timing diagnostics are archived in the evidence directory.
Unconstrained paths must be reviewed separately.
PASS applies to reported constrained timing checks only.
- All reported resource and constrained timing gates passed.
