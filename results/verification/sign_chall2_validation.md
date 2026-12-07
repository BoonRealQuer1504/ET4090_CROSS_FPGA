# P5.4.5 response and Challenge 2 evaluation

C reference revision: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb

36 exact C signatures; 18 profiles; 14036 rounds.
2057192 coefficients; 1939868 packed response bytes.
2072956 input transfers; 4012824 output comparisons; 246680 stalls.
Two SHAKE transactions per case on a single engine.
Response inputs from C; full Sign integration remains pending.
Default 16-bit SHAKE domain-separation regression passed.

## Resources and constrained timing

- Total logic elements: 12,047 / 114,480 ( 11 % )
- Total registers: 5699
- Total memory bits: 1,024 / 3,981,312 ( < 1 % )
- M9Ks: 1 / 432 ( < 1 % )
- Embedded Multiplier 9-bit elements: 1 / 532 ( < 1 % )
- Minimum Fmax: 72.37 MHz
- Worst setup slack: 6.182 ns
- Worst hold slack: 0.173 ns
- Worst recovery slack: 13.137 ns
- Worst removal slack: 2.701 ns
- Worst minimum pulse width slack: 9.204 ns

Virtual-pin evaluation; not physical-board timing sign-off.
Unconstrained paths notice: yes

| Profile | Case | Rounds | Hash bytes | Cycles | Stalls |
|---:|---:|---:|---:|---:|---:|
| 0 | 0 | 157 | 17616 | 143012 | 2373 |
| 0 | 1 | 157 | 17616 | 143001 | 2366 |
| 1 | 0 | 256 | 28704 | 232955 | 3851 |
| 1 | 1 | 256 | 28704 | 232965 | 3852 |
| 2 | 0 | 520 | 58272 | 473254 | 7813 |
| 2 | 1 | 520 | 58272 | 473230 | 7812 |
| 3 | 0 | 239 | 39244 | 321587 | 5621 |
| 3 | 1 | 239 | 39244 | 321592 | 5622 |
| 4 | 0 | 384 | 63024 | 516698 | 9022 |
| 4 | 1 | 384 | 63024 | 516682 | 9023 |
| 5 | 0 | 580 | 95168 | 780262 | 13618 |
| 5 | 1 | 580 | 95168 | 780297 | 13618 |
| 6 | 0 | 321 | 70684 | 578573 | 10252 |
| 6 | 1 | 321 | 70684 | 578601 | 10250 |
| 7 | 0 | 512 | 112704 | 922301 | 16338 |
| 7 | 1 | 512 | 112704 | 922334 | 16340 |
| 8 | 0 | 832 | 183104 | 1498880 | 26535 |
| 8 | 1 | 832 | 183104 | 1498884 | 26534 |
| 9 | 0 | 147 | 9146 | 61609 | 897 |
| 9 | 1 | 147 | 9146 | 61626 | 899 |
| 10 | 0 | 256 | 15904 | 107016 | 1553 |
| 10 | 1 | 256 | 15904 | 106997 | 1552 |
| 11 | 0 | 512 | 31776 | 213906 | 3086 |
| 11 | 1 | 512 | 31776 | 213890 | 3085 |
| 12 | 0 | 224 | 19984 | 133950 | 1833 |
| 12 | 1 | 224 | 19984 | 133950 | 1832 |
| 13 | 0 | 268 | 23900 | 160319 | 2183 |
| 13 | 1 | 268 | 23900 | 160267 | 2184 |
| 14 | 0 | 512 | 45616 | 305781 | 4168 |
| 14 | 1 | 512 | 45616 | 305781 | 4167 |
| 15 | 0 | 300 | 36064 | 239759 | 3286 |
| 15 | 1 | 300 | 36064 | 239773 | 3286 |
| 16 | 0 | 356 | 42784 | 284408 | 3901 |
| 16 | 1 | 356 | 42784 | 284391 | 3899 |
| 17 | 0 | 642 | 77104 | 512528 | 7014 |
| 17 | 1 | 642 | 77104 | 512561 | 7015 |
