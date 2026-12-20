# HW10 controlled hardware benchmark

Status: PASS — 12/12 FPGA operations

Same HW04 key, fresh entropy per sign; original HW05/HW06 digests.

| Dataset / operation | Metric | n | Mean | Min | Max | Sample SD |
|---|---|---:|---:|---:|---:|---:|
| text | prepare_ms | 20 | 0.002910 | 0.001600 | 0.014300 | 0.003101 |
| image | prepare_ms | 20 | 0.876760 | 0.787800 | 0.995300 | 0.062143 |
| text_SIGN | cycles | 3 | 1741936.333333 | 1741908.000000 | 1741981.000000 | 39.145029 |
| text_SIGN | core_ms | 3 | 34.838727 | 34.838160 | 34.839620 | 0.000783 |
| text_SIGN | host_ms | 3 | 26743.333333 | 26125.000000 | 27169.000000 | 548.018552 |
| text_SIGN | backend_wall_ms | 3 | 28400.241833 | 28193.428100 | 28784.940200 | 333.472410 |
| text_VERIFY | cycles | 3 | 1145393.666667 | 1145370.000000 | 1145438.000000 | 38.423083 |
| text_VERIFY | core_ms | 3 | 22.907873 | 22.907400 | 22.908760 | 0.000768 |
| text_VERIFY | host_ms | 3 | 25715.333333 | 25487.000000 | 26081.000000 | 319.928638 |
| text_VERIFY | backend_wall_ms | 3 | 27360.282433 | 26817.986100 | 27867.729700 | 525.738765 |
| image_SIGN | cycles | 3 | 1741938.000000 | 1741916.000000 | 1741960.000000 | 22.000000 |
| image_SIGN | core_ms | 3 | 34.838760 | 34.838320 | 34.839200 | 0.000440 |
| image_SIGN | host_ms | 3 | 26351.000000 | 25930.000000 | 26791.000000 | 430.814345 |
| image_SIGN | backend_wall_ms | 3 | 27655.980067 | 27257.260600 | 28074.406400 | 408.929193 |
| image_VERIFY | cycles | 3 | 1145386.000000 | 1145369.000000 | 1145412.000000 | 22.869193 |
| image_VERIFY | core_ms | 3 | 22.907720 | 22.907380 | 22.908240 | 0.000457 |
| image_VERIFY | host_ms | 3 | 26751.666667 | 25580.000000 | 27467.000000 | 1022.923425 |
| image_VERIFY | backend_wall_ms | 3 | 28472.352633 | 27370.873500 | 29314.976800 | 997.566454 |

## Limitations

- Warm-cache preparation; includes checks and file I/O, not pure SHA-256 throughput.
- Tcl host_ms includes the FPGA core and transaction overhead; not pure JTAG latency.
- Backend wall time includes subprocess, temporary files and evidence logging; not GUI end-to-end.
- Three trials per operation; no broad statistical or side-channel claim.
- Archived SOF hash does not independently establish the currently programmed image.
- Completed Tcl output retained; timeout exceptions may not contain partial stdout.
