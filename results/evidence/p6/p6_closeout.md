# P6 R01 — Hardware closeout (direct Tcl logs)

- Smoke markers: PASS
- Cases: 10/10 compatible; 10/36 full corpus
- Profiles: 5/18 ([1, 2, 9, 10, 11])
- Case 18 negative mutations: 10/10
- Distinct cryptographic transactions: 40; successful result rows incl. repeats: 52
- Extended mock-controller fault suite: PASS
- Missing compatible cases: []
- Marker validation is not a captured shell exit code. Current file hashes do not prove historical programming identity. Review original run receipts.
- Host latency >120000 ms flagged for review, not discarded.
- External SRAM timing, CDC physical sign-off, full 18-profile hardware coverage, live GUI evidence and ASIC implementation are separate open items.

| Log | Marker audit | Exit status in log |
|---|---|---|
| case18_all.log | PASS | not captured |
| case18_quick.log | PASS | not captured |
| case18_valid_gui_20261215_013618_314834.log | PASS | 0 |
| case19_valid.log | PASS | not captured |
| case20_valid.log | PASS | not captured |
| case21_valid.log | PASS | not captured |
| case22_valid.log | PASS | not captured |
| case22_valid_gui_20261215_013803_733775.log | PASS | 0 |
| case23_valid.log | PASS | not captured |
| case2_valid.log | PASS | not captured |
| case3_valid.log | PASS | not captured |
| case4_valid.log | PASS | not captured |
| case5_valid.log | PASS | not captured |
| smoke.log | NOT PASS | not captured |
| smoke_fix03.log | PASS | not captured |

## Valid operation measurements (all-mode Case 18)

| Operation | Cycles | Core ms | Host ms |
|---|---:|---:|---:|
| KEYGEN | 5889 | 0.117780 | 370 |
| SIGN | 1741975 | 34.839500 | 27491 |
| VERIFY_VALID | 1145416 | 22.908320 | 27383 |
