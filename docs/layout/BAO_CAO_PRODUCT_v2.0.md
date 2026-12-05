# Báo cáo kết quả thiết kế v2.0: `tt_um_hust_apb_uart`, bản `baud_gen` B (tổng hợp, layout, STA, GLS)

Ngày chạy: 2026-12-05. Người lập: Lương Xuân Thanh. Tài liệu để trao đổi với thầy và các anh chị khoá trên.

**Trạng thái: bản nháp, chờ GLS.** Báo cáo này nằm trên branch `ppa/baud-b`. Mục 8 (GLS) đang chờ Nhật chạy lại GLS cho netlist của bản này. Khi có GLS, báo cáo này sẽ thay `BAO_CAO_PRODUCT_v1.0.md` trên `main`, và RTL cũ trên `main` sẽ được lưu sang branch `v1.0`.

**Phạm vi RTL.** Mọi số liệu là của RTL trên `ppa/baud-b`. So với `main` (v1.0), chỉ `src/baud_gen.v` thay đổi (commit `1ade4c4`), xem mục 1.

**Kết luận.**
- Tổng hợp (Yosys 0.62, bản LibreLane dùng): top TT 10 383.7 µm², giảm 304.1 µm² (−2.8 %) so với v1.0. Lint sạch, LEC giữa RTL và netlist tổng hợp tương đương. STA trước layout không có vi phạm setup (mục 3).
- LibreLane chạy hết flow trên template Tiny Tapeout, tile 1×1. Các tiêu chí bắt buộc về layout đều đạt:
  - setup WS +22.249 ns ở corner xấu nhất (max_ss),
  - hold WS +0.109 ns (min_ff),
  - Magic DRC = 0, LVS khớp, antenna = 0,
  - LEC giữa RTL và netlist sau layout tương đương.
- Sau layout: diện tích cell 13 624.3 µm² (−3.5 %), utilization 82.6 % (v1.0: 85.6 %), công suất nom_tt 0.526 mW (−1.9 %).
- Việc mở: 167 vi phạm max slew (chỉ ở corner ss) và 1 vi phạm max fanout (gốc cây clock); KLayout DRC của top TT chưa có số; **GLS chưa chạy cho bản này**; GitHub Actions chưa chạy. Mục 10 liệt kê các câu hỏi.

## 1. Thay đổi so với v1.0

Chỉ một dòng trong `src/baud_gen.v`, phép so sánh tạo tick:

```verilog
assign tick = en & ({1'b0, cnt_q} >= target);   // v1.0: ==
```

- **Khi BAUD cố định:** tick giống hệt v1.0, vì `cnt_q` bắt đầu từ 0 sau `clr` và không bao giờ vượt `target`. Đã kiểm bằng cách duyệt hết mọi tổ hợp `cnt_q`, `div_int`, `carry`, và bằng testbench ngẫu nhiên so tick từng chu kỳ với v1.0 (divisor 1 và 4095, fraction 0 và 15, có lúc `en` dừng).
- **Chỉ khác** khi BAUD được ghi trong lúc RX đang kiểm start bit (`S_START`). Lúc đó `rx_busy = 0`, nên E4 cho phép ghi. Nếu `target` mới nhỏ hơn `cnt_q`:
  - v1.0 phải chờ counter quay vòng qua 4096, khoảng 4 088 chu kỳ (164 µs ở 25 MHz), và bỏ qua các start bit mới trong lúc chờ.
  - v2.0 tick ngay chu kỳ sau.
  - Khung đang nhận bị hỏng ở cả hai bản, vì bên gửi dùng tốc độ cũ.
- Spec dòng 118 ("cấu hình không bao giờ đổi giữa khung") chưa tính tới cửa sổ `S_START` này. Cần chốt hành vi mong muốn trong spec.
- TX không bị ảnh hưởng: E4 chặn ghi BAUD khi `tx_done = 0`, và `baud_gen` của TX không chạy khi TX rảnh.

Kiểm tra RTL đã chạy cho bản này: Verilator lint 0 warning; 20/20 test APB công khai (cocotb, seed 1); test wrapper TT (`test/`) PASS. Chưa có test hệ thống riêng cho trường hợp ghi BAUD trong `S_START`.

## 2. Đối chiếu checklist G7–G9

| Cổng | Tiêu chí | Kết quả | Trạng thái |
|---|---|---|---|
| G7 | LibreLane hết flow trên template TT, tile 1×1 | `runs/wokwi` hoàn tất, `info.yaml: tiles "1x1"` | Đạt |
| G7 | WS setup, hold sau route ≥ 0 | setup +22.249 ns, hold +0.109 ns, TNS = 0 ở cả 9 corner | Đạt |
| G8 | GLS có SDF ở tt, ss, ff đạt 20 test công khai | chờ Nhật chạy cho netlist bản này (mục 8) | Chưa làm |
| G9 | DRC Magic = 0 | 0 | Đạt |
| G9 | DRC KLayout = 0 | flow TT không chạy (`RUN_KLAYOUT_DRC: 0` theo template); precheck TT sẽ chạy | Chưa có số |
| G9 | LVS khớp, antenna = 0 | LVS 0 lỗi (thiết bị, net, chân); antenna 0 net, 0 chân | Đạt |
| G9 | GitHub Actions của repo TT xanh | chưa push lên `main` | Chưa làm |
| G9 | Báo cáo đủ 10 mục phần E | chưa làm | Chưa làm |

## 3. Tổng hợp và STA trước layout

Chạy ngày 2026-12-05 trong nix-shell LibreLane 3.0.14 (Yosys 0.62, OpenSTA 2.7.0): `make lint synth sta_all lec_syn` cho top TT, `make TOP=apb_uart synth sta_all lec_syn` cho `apb_uart`.
- Tổng hợp: `synth/synth.tcl`, thư viện corner tt, cùng danh sách `dont_use` với LibreLane.
- STA: `sta/sta.tcl`, clock lý tưởng (chưa có CTS), không có điện dung dây. SDC là `constraints/tt_wrapper.sdc` và `constraints/apb_uart.sdc`.
- Số ở mục này chỉ để ước lượng; số sign-off là số sau route (mục 4–6).

**Lưu ý phiên bản Yosys.** Diện tích của bản B phụ thuộc phiên bản Yosys: 10 383.7 µm² với 0.62 (LibreLane, dùng trong báo cáo này) và 10 244.8 µm² với 0.71+34 (oss-cad-suite). Bản v1.0 ra 10 687.8 µm² ở cả hai phiên bản.

### 3.1 Kết quả tổng hợp (Yosys 0.62)

| Hạng mục | Top TT v2.0 | Top TT v1.0 | `apb_uart` v2.0 | `apb_uart` v1.0 |
|---|---:|---:|---:|---:|
| Diện tích cell (µm²) | **10 383.7** | 10 687.8 | **8 141.6** | 8 755.9 |
| Thay đổi | **−304.1 (−2.8 %)** | — | **−614.3 (−7.0 %)** | — |
| Số cell chuẩn | 863 | 878 | 702 | — |
| Flip-flop (không reset) | 181 (97) | 181 (97) | 126 (59) | 126 (59) |
| Lint (Verilator `-Wall`) | PASS, 0 warning | PASS | — | — |
| LEC RTL ↔ netlist Yosys | PASS, 70 partition | PASS | PASS, 68 partition | — |

Số flip-flop không đổi: thay đổi chỉ nằm ở logic tổ hợp của bộ so sánh trong hai instance `baud_gen` (TX và RX).

### 3.2 STA trước layout

| Top | Corner | Setup WS (ns) | Hold WS (ns) | Max slew / cap / fanout (số chân) |
|---|---|---:|---:|---|
| `tt_um_hust_apb_uart` | ss | 23.130 | 0.424 | 193 / 1 / 24 |
| | tt | 23.431 | 0.096 | 97 / 1 / 24 |
| | ff | 23.540 | **−0.021** (TNS −0.154) | 86 / 1 / 24 |
| `apb_uart` | ss | 18.099 | 0.424 | 69 / 1 / 14 |
| | tt | 21.206 | 0.096 | 69 / 1 / 14 |
| | ff | 22.297 | **−0.021** (TNS −0.105) | 69 / 1 / 14 |

- **Đường setup xấu nhất:** top TT `ui_in[2]` (`spi_cs_n`) → `uo_out[2]` (`spi_miso`); `apb_uart` `paddr[6]` → `pslverr`. Cả hai là đường tổ hợp vào-ra, không qua `baud_gen`, nên setup WS giống v1.0.
- **Hold âm ở ff:** cặp FF `u_core.u_sync_cts.meta_q` → `sync_q` của `sync_2ff`, nối thẳng không có logic. Đây là kết quả dự kiến khi chưa có CTS; sau route hold đạt (mục 4).
- **Vi phạm slew/cap/fanout trước layout là dự kiến** vì resizer chưa chạy. Ví dụ `rst_n` kéo 85 tải.

## 4. Timing sau route

Số liệu lấy từ STA của LibreLane có SPEF, ở 9 corner. STA của nhóm (`make sta_post`) chạy lại 3 corner chính và ra cùng số: ss/max 22.250 / 0.900, tt/nom 22.994 / 0.329, ff/min 23.263 / 0.109 ns. Clock 40 ns (25 MHz), uncertainty 0.25 ns, input/output delay 8 ns.

| Corner | Setup WS (ns) | Hold WS (ns) |
|---|---:|---:|
| max_ss_100C_1v60 | **22.249** (xấu nhất) | 0.900 |
| nom_ss_100C_1v60 | 22.265 | 0.894 |
| min_ss_100C_1v60 | 22.282 | 0.886 |
| max_tt_025C_1v80 | 22.985 | 0.333 |
| nom_tt_025C_1v80 | 22.993 | 0.329 |
| min_tt_025C_1v80 | 23.003 | 0.325 |
| max_ff_n40C_1v95 | 23.250 | 0.113 |
| nom_ff_n40C_1v95 | 23.256 | 0.112 |
| min_ff_n40C_1v95 | 23.262 | **0.109** (xấu nhất) |

- **Đường critical (setup, max_ss):** `ui_in[2]` → `uo_out[2]`, như v1.0. Bên trong không có đường reg→reg nào gần tới hạn.
- **Clock skew xấu nhất:** setup 0.276 ns, hold −0.332 ns; riêng max_ss là 0.322 / −0.468 ns.
- So với v1.0 (setup 21.998, hold 0.112 ns): setup tốt hơn 0.251 ns, hold gần như không đổi. Cả hai bản đều dư rất nhiều, nên chênh lệch này không có ý nghĩa về hiệu năng.

## 5. Diện tích, cell và công suất

| Hạng mục | v2.0 | v1.0 | Thay đổi |
|---|---:|---:|---:|
| Die | 161.00 × 111.52 µm (tile 1×1) | như v2.0 | — |
| Diện tích core | 16 493.3 µm² | 16 493.3 µm² | — |
| Diện tích cell, không tính fill | **13 624.3 µm²** | 14 117.3 µm² | **−493.0 (−3.5 %)** |
| Utilization | **82.6 %** | 85.6 % | −3.0 điểm |
| Số instance (gồm fill, tap) / cell chuẩn | 2 302 / 1 328 | 2 213 / 1 384 | — |
| Dây route / via | 28 392 µm / 8 142 | 37 590 µm / 9 248 | −24 % / −12 % |
| Công suất tổng, nom_tt | **0.526 mW** | 0.536 mW | −1.9 % |
| IR drop xấu nhất | 0.038 mV | 0.049 mV | — |

| Loại cell | Số lượng | Diện tích (µm²) |
|---|---:|---:|
| Logic tổ hợp | 619 | 5 724.2 |
| Flip-flop | 181 | 4 270.4 |
| Fill | 974 | 2 869.0 |
| Buffer sửa timing (gồm 159 buffer hold) | 214 | 2 087.0 |
| Buffer clock (CTS) | 64 | 1 158.6 |
| Tap | 225 | 281.5 |
| Inverter / buffer | 18 / 7 | 67.6 / 35.0 |

So với v1.0, logic tổ hợp giảm 48 cell và 470.5 µm². Flip-flop, buffer clock và tap không đổi. Layout tăng khoảng 3 240 µm² so với số tổng hợp, chủ yếu do buffer sửa timing và hold, buffer clock và tap. Phần chênh lệch sau layout còn gồm cả biến động giữa các lần chạy PnR; so sánh chính xác nhất là ở mức tổng hợp (mục 3.1).

Công suất theo corner (mW), từ `report_power` của bước `openroad-stapostpnr`, có SPEF sau route:

| Corner | Internal | Switching | Leakage | Tổng |
|---|---:|---:|---:|---:|
| max_ss_100C_1v60 | 0.331 | 0.089 | 0.008561 | 0.428 |
| nom_ss_100C_1v60 | 0.330 | 0.085 | 0.008561 | 0.424 |
| min_ss_100C_1v60 | 0.330 | 0.082 | 0.008561 | 0.421 |
| max_tt_025C_1v80 | 0.416 | 0.115 | 0.000008 | 0.531 |
| **nom_tt_025C_1v80** | 0.415 | 0.110 | 0.000008 | **0.526** (điển hình) |
| min_tt_025C_1v80 | 0.415 | 0.106 | 0.000008 | 0.521 |
| max_ff_n40C_1v95 | 0.479 | 0.137 | 0.000020 | **0.616** (lớn nhất) |
| nom_ff_n40C_1v95 | 0.479 | 0.132 | 0.000020 | 0.610 |
| min_ff_n40C_1v95 | 0.479 | 0.127 | 0.000020 | 0.605 |

- `power__total` = 0.616 mW trong `metrics.json` là giá trị lớn nhất trong 9 corner (max_ff), không phải giá trị ở tt.
- Activity là mặc định của OpenSTA (vectorless), nên đây là số ước lượng.
- Ở nom_tt: clock 52.7 %, flip-flop 38.5 %, tổ hợp 8.8 %. Phần giảm so với v1.0 nằm ở công suất switching (0.110 so với 0.120 mW), do dây ngắn hơn và ít logic tổ hợp hơn.

## 6. Kiểm tra vật lý và tương đương

| Kiểm tra | Kết quả |
|---|---|
| Route DRC (OpenROAD) | 0 |
| Magic DRC | 0 |
| KLayout DRC | chưa chạy (xem mục 9.3) |
| LVS (Netgen) | 0 lỗi: thiết bị, net và chân đều khớp |
| Antenna | 0 net, 0 chân vi phạm (không cần chèn diode; v1.0 chèn 3) |
| Max cap | 0 vi phạm |
| LEC RTL ↔ netlist sau layout (eqy) | `LEC PASS`, 70 partition, `eqy rc=0` |

## 7. Layout `apb_uart` dùng cho GLS

Testbench `pub_hid_tb/` nối vào cổng APB của `apb_uart`, không nối được vào top TT. Vì vậy nhóm harden riêng `apb_uart` (`make harden_apb`, `flow_sta_layout/librelane_apb_uart/config.json`) chỉ để lấy netlist và SDF. Layout này **không được tape-out**.

Run `librelane_apb_uart/runs/RUN_2026-12-05_09-51-28`, harden trên `ppa/baud-b`. LEC giữa RTL bản B và netlist sau layout: PASS (52 partition).

| Hạng mục | `apb_uart` v2.0 | `apb_uart` v1.0 (`RUN_2026-12-04_10-05-28`) |
|---|---:|---:|
| Die | 154.91 × 165.63 µm | 157.14 × 167.86 µm |
| Diện tích cell, không tính fill | **10 641.5 µm²** (1 209 cell) | 11 010.6 µm² (1 253 cell) |
| Flip-flop | 126 (3 015.4 µm²) | 126 (3 015.4 µm²) |
| Utilization | 52.4 % | 52.4 % |
| Setup WS max_ss / nom_tt / min_ff (ns) | 13.963 / 19.225 / 21.023 | 13.131 / 18.717 / 20.674 |
| Hold WS xấu nhất (ns) | 0.108 (min_ff) | 0.107 |
| Buffer hold | 66 | 80 |
| Max slew / fanout / cap | **176** (chỉ ở ss) / 1 / 0 | 88 / 1 / 0 |
| Magic DRC / KLayout DRC / LVS / antenna | 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 |
| Công suất nom_tt (activity mặc định) | 0.305 mW | 0.307 mW |

- Đường critical (max_ss): `pstrb[1]` → `pslverr`, đường tổ hợp vào-ra của cổng APB.
- Die khác v1.0 vì `apb_uart` dùng `FP_SIZING: relative` (`FP_CORE_UTIL 40`), nên kích thước tự co theo diện tích tổng hợp.
- Số vi phạm slew tăng từ 88 lên 176 dù logic ít hơn. Nguyên nhân giống top TT (mục 9.1): resizer dùng `clkdlybuf4s25_1` cho 33 buffer `fanout*` và 36 buffer `input*`. Số vi phạm thay đổi theo vị trí đặt cell giữa các lần chạy. Slew xấu nhất là 1.102 ns tại `_0839_/A`, vẫn dưới giới hạn khoảng 1.5 ns của thư viện.

## 8. GLS sau layout: chờ cập nhật

**Chưa chạy cho bản này.** Nhật sẽ chạy lại GLS trên netlist và SDF của run `RUN_2026-12-05_09-51-28` ở mục 7, theo quy trình trong `flow_sta_layout/gls/` (branch `luong-son-tung`, `run_q25.sh`, `run_all_q25.sh`, Questa FSE 25.1).

| Corner (SDF) | Public (20 test P) | Hidden (108 test H) |
|---|---|---|
| nom_tt_025C_1v80 | _chờ cập nhật_ | _chờ cập nhật_ |
| nom_ss_100C_1v60 | _chờ cập nhật_ | _chờ cập nhật_ |
| nom_ff_n40C_1v95 | _chờ cập nhật_ | _chờ cập nhật_ |

Tham khảo v1.0 (netlist `RUN_2026-12-04_10-05-28`, seed 1): public 20/20 PASS ở tt, ss, ff; hidden 22/108 PASS ở tt (chưa chạy hết). Không có vi phạm timing hay lỗi annotate SDF. Timing check ở 2 FF đồng bộ tầng 1 được tắt.

Cần lưu ý khi chạy:
- Gói netlist phải lấy từ `RUN_2026-12-05_09-51-28/final/` (`nl/apb_uart.nl.v`, `sdf/nom_*`), không lấy run v1.0.
- Tên instance của 2 FF đồng bộ tầng 1 đổi theo netlist mới; `run_q25.sh` tự tìm chúng qua chân Q nối `*meta_q`, nên không cần sửa tay.
- Nên thêm một ca ghi BAUD trong `S_START`, là trường hợp duy nhất bản B đổi hành vi (mục 1).

## 9. Vấn đề cần lưu ý

### 9.1 Max slew: 167 vi phạm, chỉ ở corner ss

| Corner | max | nom | min |
|---|---:|---:|---:|
| ss_100C_1v60 | 167 | 160 | 117 |
| tt_025C_1v80 | 0 | 0 | 0 |
| ff_n40C_1v95 | 0 | 0 | 0 |

- Slew xấu nhất: 0.927 ns tại `_0858_/A2` (slack −0.177 ns). v1.0 là 1.05 ns.
- **Nguyên nhân** giống v1.0 (phân tích chi tiết trong `BAO_CAO_PRODUCT_v1.0.md`, mục 7.1):
  1. Resizer chọn `clkdlybuf4s25_1`, một cell delay yếu, cho 36 buffer `fanout*` và 6 buffer `input*`.
  2. Slew chỉ được sửa một lần sau placement với điện dung ước lượng; `RUN_POST_GRT_DESIGN_REPAIR` mặc định tắt.
  3. Các bước STA giữa flow chỉ báo số ở corner tt.
- **Nguồn của giới hạn 0.75 ns:** cấu hình flow do open_pdks viết sẵn cho LibreLane (`sky130A/libs.tech/openlane/sky130_fd_sc_hd/config.tcl`), không phải quy định của foundry. Thư viện cho phép khoảng 1.44–1.5 ns.
- **Mức độ:** timing đã tính với slew thật và còn dư 22 ns. Spec và precheck TT không xét slew, nhưng `make metrics` báo FAIL ở mục này.
- **Hướng sửa đề xuất (chưa làm):** thêm vào `src/config.json`:
  ```json
  "EXTRA_EXCLUDED_CELLS": ["sky130_fd_sc_hd__clkdlybuf4s25_*"],
  "RUN_POST_GRT_DESIGN_REPAIR": 1
  ```

### 9.2 Max fanout: 1 vi phạm ở gốc cây clock

`clkbuf_0_clk/X` (`clkbuf_16`) kéo 16 `clkbuf_8`, vượt `MAX_FANOUT_CONSTRAINT = 10` (cấu hình open_pdks, áp cho cả net clock qua `base.sdc`). Skew, slew và timing của clock vẫn đạt. Đề xuất chấp nhận và giải thích, như v1.0.

### 9.3 KLayout DRC chưa có số liệu

Template TT đặt `RUN_KLAYOUT_DRC: 0` và ghi chú không sửa phần này. Precheck của TT (`tt/precheck/precheck.py`) và job `precheck` trong `.github/workflows/gds.yaml` chạy KLayout FEOL, BEOL và offgrid. Run `apb_uart` (mục 7) bật KLayout DRC và ra 0 lỗi, nhưng đó là layout khác, không thay được số của top TT.

### 9.4 Mật độ placement

Utilization giảm từ 85.6 % xuống 82.6 %, nhưng vẫn cao. Nếu sau này thêm DFT (scan), cần xem lại khả năng route.

### 9.5 Chân `tx_done` là tín hiệu giải mã tổ hợp

Không đổi so với v1.0: `tx_done = (state_q == S_IDLE)` đi thẳng ra `uo_out[3]`, có thể glitch ở các chuyển `001 → 010` và `011 → 100`. Trong chip mọi chỗ dùng đều đồng bộ. Chân ra chỉ đúng khi lấy mẫu đồng bộ theo `clk`.

### 9.6 Trạng thái mã nguồn của run

- Top TT: `runs/wokwi`, harden ngày 2026-12-05 (08:59–09:02) trên commit `3429ce2` (`runs/wokwi/final/commit_id.json`). Run này đã ghi đè run v1.0; số v1.0 được giữ trong `BAO_CAO_PRODUCT_v1.0.md`.
- `apb_uart`: `RUN_2026-12-05_09-51-28`, harden trên `ppa/baud-b`. Run không ghi commit; LEC với RTL bản B PASS, nên netlist khớp với `src/` của branch.
- `src/` trên `ppa/baud-b` không đổi từ commit `1ade4c4` tới hiện tại (các commit sau chỉ sửa tài liệu và `.gitignore`).

## 10. Câu hỏi cho thầy và các anh chị

1. Khi chấm phần synth, STA và layout, bộ file của ban chấm (script tổng hợp, SDC, cấu hình LibreLane) là bản cho thiết kế có I2C hay không có I2C?
2. Vi phạm slew ở corner ss (0.927 ns, trên giới hạn flow 0.75 ns nhưng dưới khoảng 1.5 ns của thư viện) có cần sửa để sign-off không? Nếu sửa, hướng đề xuất ở mục 9.1 có được chấp nhận không?
3. Fanout 16 ở gốc cây clock có cần xử lý, hay chấp nhận như kết quả của CTS?
4. Nếu phải sửa câu 2 hoặc 3, nhóm có được thêm khoá vào `src/config.json` không, khi yêu cầu là dùng "LibreLane cấu hình chung"?
5. KLayout DRC: lấy kết quả từ precheck TT (Actions) có được tính cho mục "DRC KLayout = 0" không?
6. Bản B đổi hành vi khi ghi BAUD trong lúc RX kiểm start bit (mục 1). Hành vi này có chấp nhận được không, và có cần ghi vào spec?

## 11. Cách tái lập

```bash
nix-shell ~/librelane/shell.nix
export PDK_ROOT=$HOME/.ciel
git switch ppa/baud-b              # không chuyển branch khi đang harden
cd flow_sta_layout
make all                           # lint, synth, sta_all, lec_syn
make harden                        # top TT, kết quả ở ../runs/wokwi/final/
make signoff                       # sta_post + lec_pnr + metrics
make TOP=apb_uart synth sta_all lec_syn
make harden_apb                    # apb_uart cho GLS, kết quả ở librelane_apb_uart/runs/<tag>/final/
make TOP=apb_uart sta_post lec_pnr metrics
```

`make metrics` thoát với mã lỗi vì hai mục slew và fanout (mục 9.1, 9.2); các bước khác đều đạt.

| Thành phần | Phiên bản / đường dẫn |
|---|---|
| LibreLane | 3.0.14 (nix-shell): Yosys 0.62, OpenSTA 2.7.0 |
| PDK | sky130A, ciel `8afc8346a57fe1ab7934ba5a6056ea8b4307` |
| tt-support-tools | `main` @ `76fd03a5` |
| Config | `src/config.json` (không đổi so với v1.0) |
| Số liệu gốc (top TT) | `runs/wokwi/final/metrics.json`, `flow_sta_layout/out/tt_um_hust_apb_uart/{synth,sta,lec,metrics.md}` |
| Layout cho GLS | `flow_sta_layout/librelane_apb_uart/runs/RUN_2026-12-05_09-51-28/final/` |
| GLS | chờ cập nhật; quy trình ở branch `luong-son-tung`, `flow_sta_layout/gls/` |
