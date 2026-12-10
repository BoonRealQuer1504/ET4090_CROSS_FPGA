# P5.6 CROSS unified system integration

RTL simulation: PASS (quick)
C reference: 7e9a4d93ab072b7c59f89589d0eb2d90751330fb
10 transactions; KeyGen 2; Sign 2; Verify accepted 2; rejected 4.
Transcript copies counted once: 2.
Total RTL cycles: 7240120
Chained RTL key and signature data; logical scratch; no external reset between commands.
External entropy; no secure RNG or RAM zeroization.

| case | profile | op | variant | verified | in | out | cycles | reads | writes | stalls | ms at 50 MHz |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 0 | 0 | 32 | 109 | 13584 | 0 | 0 | 0 | 0.272 |
| 0 | 0 | 1 | 0 | 0 | 112 | 18432 | 1956269 | 86288 | 93586 | 8072 | 39.125 |
| 0 | 0 | 2 | 0 | 1 | 18541 | 0 | 909913 | 52000 | 50430 | 2874 | 18.198 |
| 0 | 0 | 2 | 1 | 0 | 18541 | 0 | 909918 | 52000 | 50430 | 2877 | 18.198 |
| 0 | 0 | 2 | 7 | 0 | 18541 | 0 | 909918 | 52000 | 50430 | 2813 | 18.198 |
| 18 | 9 | 0 | 0 | 0 | 32 | 86 | 5900 | 0 | 0 | 0 | 0.118 |
| 18 | 9 | 1 | 0 | 0 | 112 | 11980 | 916855 | 45613 | 41883 | 3560 | 18.337 |
| 18 | 9 | 2 | 0 | 1 | 12066 | 0 | 539255 | 31387 | 29167 | 829 | 10.785 |
| 18 | 9 | 2 | 1 | 0 | 12066 | 0 | 539252 | 31387 | 29167 | 799 | 10.785 |
| 18 | 9 | 2 | 7 | 0 | 12066 | 0 | 539256 | 31387 | 29167 | 829 | 10.785 |
