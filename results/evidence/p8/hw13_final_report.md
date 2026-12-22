# Nghiệm thu CROSS FPGA R02 — Phase 8

Ngày kiểm thử: 22/12/2026. DE2-115, EP4CE115F29C7, clock 50 MHz; Quartus Prime Lite 18.1 và ModelSim 10.5b.

- Baseline R01: `d27099e90941db8ca22b7a881aa49f18744560ca`.
- GUI: CROSS Security Studio R02 FIX01.
- Kết quả: PASS chức năng prototype trong phạm vi đã kiểm thử; không phải sign-off toàn bộ thiết kế.
- Nguồn: validator HW13.2, log gốc, số liệu chép từ ảnh thực nghiệm và quan sát người vận hành.
- SHA-256 SOF: `fa0c442e634596de6fbe521d4e9ec1dd9583a4c2a0289110ef7c7b995fbd7b71`.
- SHA-256 GUI (LF): `ed717adfdd9b86099c30e491dcd61021020dd9d6c07c8c15f509badfb1793ce5`.

## 1. Tài nguyên và timing

| Chỉ tiêu | R01 | R02 |
|---|---:|---:|
| Logic elements | 56681 | 57538 |
| Registers | 24765 | 25393 |
| Memory bits | 1789341 | 1789341 |
| M9K | 268 | 268 |
| Embedded 9-bit multiplier | 25 | 25 |
| Fmax nhỏ nhất của clk (MHz) | 52.74 | 53.81 |
| Pin sử dụng | 47 | 124 |

Dashboard riêng: 934 LE, 628 registers. Tăng ròng 857 LE (1,51% so với R01). Pin location và I/O standard 124/124. 30/30 dòng slack summary dương, TNS=0, chỉ trong phạm vi đã constraint. Clock JTAG 10 MHz là constraint do IP khai báo, không phải tốc độ đo. Compile 0 errors, 561 warnings, không có critical warning theo log kiểm tra.

| Timing check | Worst slack (ns) |
|---|---:|
| Setup | 1.416 |
| Hold | 0.103 |
| Recovery | 7.599 |
| Removal | 0.655 |
| Minimum Pulse Width | 9.199 |

## 2. Ma trận nghiệm thu

| Mốc | Kết quả và bằng chứng |
|---|---|
| P8A ModelSim | 9/9 suite PASS; lưu lần dashboard ban đầu FAIL và fix01 PASS |
| P8B GUI | 12/12 Mock + fixture, Windows; nút Sign/Verify kiểm tra trực quan |
| HW01 | Programming + smoke PASS, checksum 0x02A8476B |
| HW02 | READY, HEX blank và trạng thái LED quan sát từ ảnh; chu kỳ heartbeat không đo bằng ảnh tĩnh |
| HW03 | KeyGen PASS; SK 32 B, PK 54 B; HEX khớp GUI |
| HW04 | Sign + Self-Verify PASS qua GUI; ảnh board tại Sign DONE, không có ảnh riêng Self-Verify |
| HW05–06 | Verify văn bản gốc VALID và sửa đổi INVALID; GUI/HEX khớp |
| HW07 | Sign ảnh, Verify gốc VALID, thêm 37 B metadata INVALID; thiếu số cycles riêng của Self-Verify ảnh |
| HW08 | 7/7 đối chiếu GUI/HEX ứng dụng; thêm 1 đối chiếu Sign reference ở HW09 |
| HW09 | 6 lượt, 28/28 giao dịch (25 giao dịch phân biệt theo vector/operation), 5 profile, 10 mutation bị từ chối |
| HW10 | 17/17 lần đạt: 3 valid, 9 invalid, 5 preflight; lần đầu không đạt được bảo lưu |
| HW11 | 8/8 outer signature và freshness; 4 Verify FPGA, 4 kiểm tra Host |
| HW12 | Log 6 trạng thái đúng thứ tự, cùng phiên HARDWARE; không có ảnh HEX sau phục hồi |
| HW13 | Validator PASS; freeze bằng commit/tag riêng, kiểm tra remote sau push |

## 3. Số liệu ứng dụng (chép từ ảnh)

| Test | Operation | Cycles | Core ms @50 MHz | Host ms | HEX cycles |
|---|---|---:|---:|---:|---:|
| HW03 | KeyGen | 5897 | 0.117940 | 363 | 5897 |
| HW04 | Sign text | 1741953 | 34.839060 | 26900 | 1741953 |
| HW04 | Self-Verify text | 1145367 | 22.907340 | 26996 | N/A |
| HW05 | Verify text valid | 1145367 | 22.907340 | 27749 | 1145367 |
| HW06 | Verify text invalid | 1145393 | 22.907860 | 25837 | 1145393 |
| HW07 | Sign image | 1741956 | 34.839120 | 26614 | 1741956 |
| HW07 | Verify original image | 1145404 | 22.908080 | 27124 | 1145404 |
| HW07 | Verify modified image | 1145390 | 22.907800 | 26135 | 1145390 |
| HW09 | Case 18 reference Sign | 1741975 | 34.839500 | 26677 | 1741975 |
| HW12 | Recovered valid | 1145367 | 22.907340 | 27291 | N/A |
| HW12 | Recovered invalid | 1145393 | 22.907860 | 26724 | N/A |

Dữ liệu ký văn bản 10 B, ảnh 473831 B, ảnh thêm metadata 473868 B; cả hai container chữ ký 12023 B, raw signature 11980 B. Digest domain-separated SHA-256 32 B do Host tạo. Host time bao gồm core, giao tiếp và điều khiển; chưa tách riêng thông lượng JTAG.

## 4. Reference regression: cùng vector R01/R02

| Case | Profile | KeyGen cycles | Sign cycles | Verify cycles |
|---:|---:|---:|---:|---:|
| 2 | 1 | 13561 | 6100535 | 2250808 |
| 4 | 2 | 13561 | 12178555 | 3856852 |
| 18 | 9 | 5889 | 1741975 | 1145416 |
| 20 | 10 | 5885 | 3073376 | 1569680 |
| 22 | 11 | 5888 | 6015746 | 2816560 |

15/15 phép đối chiếu cycles với R01 trùng khớp; 0% overhead chu kỳ trên năm vector này, không suy rộng cho toàn bộ cấu hình. KeyGen và Sign byte-exact. CSV lưu đủ 28 giao dịch, gồm cả 10 mutation.

## 5. Fault và SPARK

Fault Lab: 12 Verify thực trên FPGA, 5 preflight; Verify dao động 1145383–1145420 cycles (740 ns). Lần đầu 13:25:06 không đạt, lần sau 13:27:16 đạt 17/17; chưa xác định nguyên nhân lần đầu. Replay chữ ký thường là đối chứng VALID.

SPARK synthetic: report 822 B, header 63 B, signature 11980 B, frame 12865 B, digest 32 B. S01/S02 invalid; S03 nonce mismatch; S04 truncated; S05 valid; S06 replay no active challenge; S07 old frame mismatch; S08 valid. Không kiểm chứng inner SPARK, mạng ECU hoặc TPM.

## 6. Giới hạn và hướng phát triển

- SRAM external I/O timing và CDC chưa được sign-off; TimeQuest còn đường thiếu input/output delay. Không suy diễn Fmax thành bảo đảm toàn bộ giao tiếp.
- JTAG/Host latency lớn hơn core latency; chưa đo riêng chi phí từng khâu.
- Không khẳng định constant-time hay chống side-channel.
- HW12 kiểm thử mất kết nối lúc nghỉ; không kiểm thử ngắt giữa giao dịch. Log không tự chứng minh không reset/reprogram.
- Hash SOF xác nhận file local, không phải readback mật mã FPGA.
- Các số liệu/ảnh HW02–HW08 là bằng chứng quan sát thủ công; không phải toàn bộ được validator tái đo.
- RTL Viewer / Technology Map Viewer và phân tích hướng ASIC là công việc riêng, không nằm trong phạm vi freeze Phase 8.

## 7. Tái lập và lưu trữ

- `scripts/p8/p8_r02_validate.py`: kiểm tra log, source, report và SOF trong worktree hiện có.
- `hw13_reference_metrics.csv`, `hw13_manual_metrics.csv`, `hw13_photo_manifest.csv`: số liệu và hash ảnh gốc.
- Ảnh cá nhân, file chữ ký, public key, ảnh nguồn và SOF được giữ trong archive local; secret key không đọc, không xuất, không commit.
- Tag `p8-r02-hardware-pass` là nghiệm thu chức năng prototype, không phải chứng nhận an toàn hay timing sign-off.
- `main` và tag R01 được giữ nguyên.
