# P5.3 KeyGen evaluation

Reference revision: `7e9a4d93ab072b7c59f89589d0eb2d90751330fb`

36/36 keypairs; 1728 input bytes; 5256 compared output bytes.
Output stall cycles: 3491.

## KeyGen-only resource evaluation

- Total logic elements: 14,025 / 114,480 ( 12 % )
- Total registers: 7275
- Total memory bits: 167,972 / 3,981,312 ( 4 % )
- M9Ks: 26 / 432 ( 6 % )
- Embedded Multiplier 9-bit elements: 1 / 532 ( < 1 % )

- Minimum reported Fmax: 64.21 MHz
- Worst setup slack: 4.425 ns
- Worst hold slack: 0.157 ns
- Worst recovery slack: 12.166 ns
- Worst removal slack: 2.783 ns
- Worst minimum pulse width slack: 9.199 ns

Virtual-pin evaluation, not physical-board sign-off. Inactive tree/challenge blocks may be pruned.
Unconstrained setup/hold notices present: yes

## Simulation latency

| Profile | Case 0 cycles | Case 1 cycles |
|---:|---:|---:|
| 0 | 36798 | 36801 |
| 1 | 36813 | 36803 |
| 2 | 36821 | 36801 |
| 3 | 79118 | 79108 |
| 4 | 79113 | 79123 |
| 5 | 79110 | 79103 |
| 6 | 140818 | 140838 |
| 7 | 140813 | 140818 |
| 8 | 140836 | 140821 |
| 9 | 14413 | 14413 |
| 10 | 14413 | 14413 |
| 11 | 14413 | 14416 |
| 12 | 29924 | 29919 |
| 13 | 29914 | 29914 |
| 14 | 29934 | 29919 |
| 15 | 51537 | 51532 |
| 16 | 51538 | 51532 |
| 17 | 51527 | 51528 |
