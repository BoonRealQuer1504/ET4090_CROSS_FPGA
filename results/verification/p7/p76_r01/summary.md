# P7.6 application regression

Software: PASS (13/13 runs)
Hardware: PENDING_HARDWARE

Host/Mock/FAKE PROCESS only. No FPGA transactions or timing measured.
Mock signatures are publicly forgeable; not CROSS security.
Elapsed seconds below are software test-run duration, not FPGA latency.

| Run | Status | Exit | Expected numbered markers | Log |
|---|---|---:|---:|---|
| R01_backend | PASS | 0 | 12 | R01_backend.log |
| R02_tcl | PASS | 0 | 8 | R02_tcl.log |
| R03_keys | PASS | 0 | 12 | R03_keys.log |
| R04_message | PASS | 0 | 13 | R04_message.log |
| R05_signature | PASS | 0 | 13 | R05_signature.log |
| R06_mock | PASS | 0 | 14 | R06_mock.log |
| R07_faults | PASS | 0 | 10 | R07_faults.log |
| R08_gui_service | PASS | 0 | 23 | R08_gui_service.log |
| R09_gui_ui | PASS | 0 | 10 | R09_gui_ui.log |
| R10_mock_text | PASS | 0 | 0 | R10_mock_text.log |
| R11_mock_file | PASS | 0 | 0 | R11_mock_file.log |
| R12_fault_text | PASS | 0 | 17 | R12_fault_text.log |
| R13_fault_file | PASS | 0 | 17 | R13_fault_file.log |

## Hardware acceptance plan (not executed)

| ID | Test | Acceptance | Status |
|---|---|---|---|
| HW01 | Load R01 SOF; check hash, P6_ID, smoke and SRAM | All P6 smoke checks pass | PENDING |
| HW02 | GUI reference vector case 18 valid and all | Byte-exact KeyGen/Sign, valid Verify, 10 negative variants rejected | PENDING |
| HW03 | GUI reference vector supported cases | 10/10 R01-compatible cases; do not claim 36/36 | PENDING |
| HW04 | Fresh hardware KeyGen and save keys | SK 32 B, PK 54 B; no secret in Git/logs | PENDING |
| HW05 | Arbitrary text sign, export and verify | 12,023 B container, original valid, changed text invalid | PENDING |
| HW06 | Arbitrary image/file sign and verify after restart | Original valid, modified file invalid; rehash current file | PENDING |
| HW07 | Application fault suite F01-F17 | 3 valid controls, 9 backend rejects, 5 preflight rejects | PENDING |
| HW08 | Hardware failure and invalid Verify exit code | No Mock fallback; rejection distinct from transport failure | PENDING |
| HW09 | Independent CROSS C reference cross-verification | C verifies FPGA signature and FPGA verifies C signature for identical digest/profile | PENDING |
| HW10 | Collect real timing and reproducibility evidence | Cycles, core and JTAG latency separately; retain raw logs | PENDING |

## Open limitations

- SRAM/CDC physical sign-off and full 18-profile board coverage are open.
- Internal RTL and physical fault injection are outside P7 application fault tests.
- Key storage is unencrypted; Windows ACL and secure erasure not validated.
- Replay freshness requires a protocol layer; F02 is an accepted control.
- C-reference interoperability of P7 arbitrary inputs remains pending.
- P6.10 logic schematic and SPARK integration remain separate work.
- Baseline checks cover specified tracked paths and eight pinned P7 source files; not all untracked files.
- Reports describe this run, not independent certification of the hardware.
