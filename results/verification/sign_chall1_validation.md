# P5.4.4 commitment digest and Challenge 1 evaluation

C reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb

36 exact reference signatures; 18 profiles; 14036 commitment pairs.
891530 input transfers; 21380 output comparisons; 9620 stall cycles.
One accepted Merkle client, four raw hash clients, one sampling client per case.
Inputs are full C-reference commitment arrays, not full RTL Sign.

## Resources and constrained timing

- Total logic elements: 14,706 / 114,480 ( 13 % )
- Total registers: 7133
- Total memory bits: 1,282,046 / 3,981,312 ( 32 % )
- M9Ks: 173 / 432 ( 40 % )
- Embedded Multiplier 9-bit elements: 0 / 532 ( 0 % )
- Minimum Fmax: 65.18 MHz
- Worst setup slack: 4.659 ns
- Worst hold slack: 0.171 ns
- Worst recovery slack: 12.838 ns
- Worst removal slack: 2.414 ns
- Worst minimum pulse width slack: 9.199 ns

Virtual-pin evaluation; not physical-board timing sign-off.
Unconstrained paths notice: yes

| Profile | Case | Rounds | Cycles | Stalls |
|---:|---:|---:|---:|---:|
| 0 | 0 | 157 | 23175 | 123 |
| 0 | 1 | 157 | 23384 | 126 |
| 1 | 0 | 256 | 65647 | 176 |
| 1 | 1 | 256 | 65856 | 177 |
| 2 | 0 | 520 | 132819 | 301 |
| 2 | 1 | 520 | 133023 | 296 |
| 3 | 0 | 239 | 52353 | 189 |
| 3 | 1 | 239 | 52586 | 189 |
| 4 | 0 | 384 | 141444 | 255 |
| 4 | 1 | 384 | 141676 | 256 |
| 5 | 0 | 580 | 213272 | 351 |
| 5 | 1 | 580 | 213519 | 356 |
| 6 | 0 | 321 | 92574 | 263 |
| 6 | 1 | 321 | 92799 | 251 |
| 7 | 0 | 512 | 245319 | 343 |
| 7 | 1 | 512 | 245562 | 346 |
| 8 | 0 | 832 | 398108 | 493 |
| 8 | 1 | 832 | 398334 | 491 |
| 9 | 0 | 147 | 21870 | 132 |
| 9 | 1 | 147 | 22085 | 135 |
| 10 | 0 | 256 | 65711 | 177 |
| 10 | 1 | 256 | 65932 | 186 |
| 11 | 0 | 512 | 130906 | 311 |
| 11 | 1 | 512 | 131128 | 315 |
| 12 | 0 | 224 | 49231 | 191 |
| 12 | 1 | 224 | 49474 | 196 |
| 13 | 0 | 268 | 99036 | 213 |
| 13 | 1 | 268 | 99273 | 214 |
| 14 | 0 | 512 | 188505 | 326 |
| 14 | 1 | 512 | 188742 | 331 |
| 15 | 0 | 300 | 86784 | 254 |
| 15 | 1 | 300 | 87018 | 256 |
| 16 | 0 | 356 | 170989 | 281 |
| 16 | 1 | 356 | 171226 | 284 |
| 17 | 0 | 642 | 307621 | 419 |
| 17 | 1 | 642 | 307852 | 417 |
