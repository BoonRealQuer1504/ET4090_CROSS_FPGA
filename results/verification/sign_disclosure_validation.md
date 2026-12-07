# P5.4.6 Seed Path and Merkle Proof evaluation

C reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb

18 profiles; 36 exact signature path/proof fields; 14036 rounds.
88676 seed leaf words; 432 Merkle root words.
193980 input transfers; 104376 output words including 16518 zero-padding words.
22592 shared SHAKE transactions; 48983 output stall cycles.
Standalone evaluation; tree reuse across Sign stages remains pending.

## Resources and constrained timing

- Total logic elements: 18,358 / 114,480 ( 16 % )
- Total registers: 8286
- Total memory bits: 1,281,534 / 3,981,312 ( 32 % )
- M9Ks: 171 / 432 ( 40 % )
- Embedded Multiplier 9-bit elements: 0 / 532 ( 0 % )
- Minimum Fmax: 65.75 MHz
- Worst setup slack: 4.790 ns
- Worst hold slack: 0.144 ns
- Worst recovery slack: 13.203 ns
- Worst removal slack: 2.811 ns
- Worst minimum pulse width slack: 9.198 ns

Virtual-pin evaluation; not physical-board timing sign-off.
Unconstrained paths notice: yes

| Profile | Case | Path nodes | Proof nodes | Padding words | Cycles | Stalls |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 0 | 82 | 82 | 0 | 21390 | 444 |
| 0 | 1 | 82 | 82 | 0 | 21403 | 457 |
| 1 | 0 | 84 | 84 | 288 | 88865 | 607 |
| 1 | 1 | 79 | 79 | 348 | 88720 | 592 |
| 2 | 0 | 108 | 108 | 252 | 177479 | 719 |
| 2 | 1 | 102 | 102 | 324 | 177312 | 708 |
| 3 | 0 | 125 | 125 | 0 | 47160 | 1067 |
| 3 | 1 | 125 | 125 | 0 | 47159 | 1066 |
| 4 | 0 | 125 | 125 | 720 | 184829 | 1382 |
| 4 | 1 | 134 | 134 | 558 | 185172 | 1383 |
| 5 | 0 | 149 | 149 | 630 | 276060 | 1529 |
| 5 | 1 | 150 | 150 | 612 | 276109 | 1540 |
| 6 | 0 | 167 | 167 | 0 | 82299 | 1937 |
| 6 | 1 | 167 | 167 | 0 | 82272 | 1910 |
| 7 | 0 | 168 | 168 | 1248 | 315182 | 2474 |
| 7 | 1 | 169 | 169 | 1224 | 315231 | 2473 |
| 8 | 0 | 206 | 206 | 1080 | 505310 | 2851 |
| 8 | 1 | 185 | 185 | 1584 | 504174 | 2765 |
| 9 | 0 | 76 | 76 | 0 | 20133 | 438 |
| 9 | 1 | 76 | 76 | 0 | 20119 | 424 |
| 10 | 0 | 86 | 86 | 180 | 88811 | 585 |
| 10 | 1 | 74 | 74 | 324 | 88468 | 554 |
| 11 | 0 | 90 | 90 | 324 | 174127 | 637 |
| 11 | 1 | 95 | 95 | 264 | 174250 | 630 |
| 12 | 0 | 119 | 119 | 0 | 44353 | 1028 |
| 12 | 1 | 119 | 119 | 0 | 44349 | 1024 |
| 13 | 0 | 105 | 105 | 594 | 130206 | 1165 |
| 13 | 1 | 103 | 103 | 630 | 130103 | 1138 |
| 14 | 0 | 133 | 133 | 576 | 243818 | 1406 |
| 14 | 1 | 142 | 142 | 414 | 244138 | 1384 |
| 15 | 0 | 153 | 153 | 0 | 76805 | 1785 |
| 15 | 1 | 153 | 153 | 0 | 76787 | 1767 |
| 16 | 0 | 139 | 139 | 1104 | 221286 | 2077 |
| 16 | 1 | 140 | 140 | 1080 | 221348 | 2089 |
| 17 | 0 | 183 | 183 | 888 | 391951 | 2476 |
| 17 | 1 | 167 | 167 | 1272 | 391147 | 2472 |
