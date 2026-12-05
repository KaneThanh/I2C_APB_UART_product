# Báo cáo kết quả thiết kế: `tt_um_hust_apb_uart` (tổng hợp, layout, STA, GLS)

Ngày chạy: 2026-11-29 (harden lần đầu), 2026-11-30 (sign-off), 2026-12-03 (harden lại trên commit `5c1eef3`; mọi số liệu trong báo cáo khớp với lần chạy này). Người lập: Lương Xuân Thanh. Tài liệu để trao đổi với thầy và các anh chị khoá trên.

**Phạm vi RTL.** Mọi số liệu tổng hợp, STA, layout và GLS trong báo cáo này là của RTL gốc trên `main`. Phần `src/` giống nhau ở các commit `5c1eef3` (run layout top TT), `3ac9584` (run layout `apb_uart` cho GLS) và `30bc7f2` (`main` hiện tại, dùng để chạy lại tổng hợp và STA trước layout).

**Kết luận.** Tổng hợp cho 10 687.8 µm² (181 FF), lint sạch, LEC giữa RTL và netlist tổng hợp tương đương, STA trước layout không có vi phạm setup (mục 2). LibreLane chạy hết flow trên template Tiny Tapeout, tile 1×1. Các tiêu chí bắt buộc về layout đều đạt:

- setup WS +21.998 ns ở corner xấu nhất (ss),
- hold WS +0.112 ns (ff),
- Magic DRC = 0,
- LVS khớp,
- antenna = 0,
- LEC giữa RTL và netlist sau layout tương đương,
- GLS có SDF: 20/20 test công khai PASS ở cả tt, ss, ff (trên netlist `apb_uart` sau layout riêng, mục 6).

Còn ba việc mở: 179 vi phạm max slew (chỉ ở corner ss) và 1 vi phạm max fanout (gốc cây clock); số liệu KLayout DRC chưa có; bộ hidden test mới chạy GLS được 22/108 ở tt; GLS của top TT và GitHub Actions chưa chạy. Nguyên nhân và hướng sửa ở mục 7.1, 7.2. Mục 8 liệt kê các câu hỏi cần thầy và các anh chị góp ý. **Chưa sửa gì** trong thiết kế hay cấu hình.

## 1. Đối chiếu checklist G7–G9

| Cổng | Tiêu chí | Kết quả | Trạng thái |
|---|---|---|---|
| G7 | LibreLane hết flow trên template TT, tile 1×1 | `make harden` exit 0, `info.yaml: tiles "1x1"` | Đạt |
| G7 | WS setup, hold sau route ≥ 0 | setup +21.998 ns, hold +0.112 ns, TNS = 0 ở cả 9 corner | Đạt |
| G8 | GLS có SDF ở tt, ss, ff đạt 20 test công khai | 20/20 PASS ở tt, ss, ff (top `apb_uart`, Questa, seed 1); hidden 22/108 PASS ở tt, chưa chạy hết | Đạt với top `apb_uart` |
| G9 | DRC Magic = 0 | 0 | Đạt |
| G9 | DRC KLayout = 0 | flow không chạy (`RUN_KLAYOUT_DRC: 0` theo template); precheck TT sẽ chạy | Chưa có số |
| G9 | LVS khớp, antenna = 0 | LVS 0 lỗi (thiết bị, net, chân); antenna 0 net, 0 chân | Đạt |
| G9 | GitHub Actions của repo TT xanh | chưa push cấu trúc mới | Chưa làm |
| G9 | Báo cáo đủ 10 mục phần E | chưa làm | Chưa làm |

## 2. Tổng hợp và STA trước layout

Chạy lại ngày 2026-12-05 trên `main` @ `30bc7f2`: `make -C flow_sta_layout lint synth sta_all lec_syn` cho top TT, và `make -C flow_sta_layout TOP=apb_uart synth sta_all` cho top `apb_uart`.
- Tổng hợp: Yosys, `synth/synth.tcl`, thư viện corner tt, cùng danh sách `dont_use` với LibreLane.
- STA: OpenSTA, `sta/sta.tcl`, clock lý tưởng (chưa có CTS), không có điện dung dây (chưa có SPEF). SDC là `constraints/tt_wrapper.sdc` cho top TT và `constraints/apb_uart.sdc` cho `apb_uart`.
- Netlist Yosys gần với netlist trong LibreLane nhưng không trùng (LibreLane dùng script ABC riêng). Số ở mục này chỉ để ước lượng; số sign-off là số sau route (mục 3–5).

### 2.1 Kết quả tổng hợp

| Hạng mục | `tt_um_hust_apb_uart` (tape-out) | `apb_uart` (dùng cho GLS) |
|---|---:|---:|
| Diện tích cell (µm²) | **10 687.8** | 8 481.9 |
| Số cell chuẩn | 878 | 721 |
| Flip-flop | 181 | 126 |
| Trong đó FF không reset (`dfxtp`) | 97 | 59 |
| Lint (Verilator `-Wall`) | PASS, 0 warning | — |
| LEC RTL ↔ netlist Yosys (eqy) | `LEC PASS`, 70 partition | — |

Hiệu số 181 − 126 = 55 FF là phần `spi2apb` của wrapper TT.

### 2.2 STA trước layout

| Top | Corner | Setup WS (ns) | Hold WS (ns) | Max slew / cap / fanout (số chân vi phạm) |
|---|---|---:|---:|---|
| `tt_um_hust_apb_uart` | ss | 23.130 | 0.424 | 148 / 2 / 23 |
| | tt | 23.431 | 0.096 | 100 / 1 / 23 |
| | ff | 23.540 | **−0.021** (TNS −0.154) | 100 / 1 / 23 |
| `apb_uart` | ss | 17.820 | 0.424 | 113 / 3 / 18 |
| | tt | 21.072 | 0.096 | 97 / 1 / 18 |
| | ff | 22.240 | **−0.021** (TNS −0.106) | 84 / 1 / 18 |

- **Đường setup xấu nhất:**
  - Top TT: `ui_in[2]` (`spi_cs_n`) → `uo_out[2]` (`spi_miso`), cùng đường critical với sau route (mục 3).
  - `apb_uart`: `paddr[6]` → `pslverr`, đường tổ hợp vào-ra của cổng APB.
- **Hold âm ở ff** là đường FF→FF trong `sync_2ff`: `u_core.u_sync_cts.meta_q` → `u_core.u_sync_cts.sync_q`, hai FF nối thẳng không có logic ở giữa. Với clock lý tưởng và không có dây, đường này nhanh hơn yêu cầu hold. Sau layout, CTS và bước sửa hold chèn buffer, nên hold sau route đạt +0.112 ns ở ff (mục 3).
- **Vi phạm slew/cap/fanout trước layout là dự kiến:** chưa có bước resizer chèn buffer. Ví dụ `rst_n` kéo 85 tải (slew 1.97 ns ở ss), `_0832_/X` kéo 38 tải. Sau layout số vi phạm fanout chỉ còn 1 (gốc cây clock) và slew còn 179 (mục 7.1).
- Recovery/removal của reset bất đồng bộ đạt ở mọi corner (slack recovery ss khoảng 30 ns, removal ff khoảng 8 ns).

## 3. Timing sau route

Số liệu lấy từ STA của LibreLane có SPEF, ở 9 corner (3 process × 3 RC). STA của nhóm (`make sta_post`, file `sta/sta_post.tcl` với `constraints/tt_wrapper.sdc`) chạy lại 3 corner chính và ra cùng số: ss/max 21.998 / 0.830, tt/nom 22.872 / 0.310, ff/min 23.191 / 0.112 ns. Clock 40 ns (25 MHz), uncertainty 0.25 ns, input/output delay 8 ns.

| Corner | Setup WS (ns) | Hold WS (ns) |
|---|---|---|
| max_ss_100C_1v60 | **21.998** (xấu nhất) | 0.830 |
| nom_ss_100C_1v60 | 22.042 | 0.822 |
| min_ss_100C_1v60 | 22.084 | 0.817 |
| max_tt_025C_1v80 | 22.847 | 0.315 |
| nom_tt_025C_1v80 | 22.872 | 0.310 |
| min_tt_025C_1v80 | 22.896 | 0.306 |
| max_ff_n40C_1v95 | 23.156 | 0.114 |
| nom_ff_n40C_1v95 | 23.174 | 0.113 |
| min_ff_n40C_1v95 | 23.191 | **0.112** (xấu nhất) |

Ghi chú:
- **Đường critical (setup, ss):** `ui_in[2]` (`spi_cs_n`) → `input4` → `_0830_` (and2b) → `_1542_` (buf) → `uo_out[2]` (`spi_miso`). Đây là đường tổ hợp vào-ra do `spi_miso = miso_q & ~spi_cs_n` trong `spi2apb.v`. Arrival 9.752 ns, trong đó 8 ns là input delay. Bên trong design không có đường reg→reg nào gần tới hạn.
- **Recovery/removal của reset bất đồng bộ:** không có vi phạm (`recrem.rpt`: "No paths found" với `-violators`).
- **Clock skew xấu nhất:** setup 0.278 ns, hold −0.333 ns. Riêng corner max_ss là 0.328 / −0.473 ns.

## 4. Diện tích, cell và công suất

| Hạng mục | Giá trị |
|---|---|
| Die | 161.00 × 111.52 µm (tile 1×1) |
| Diện tích core | 16 493.3 µm² |
| Diện tích cell, không tính fill | 14 117.3 µm² |
| Utilization | **85.6 %** |
| Số instance (gồm fill, tap) / cell logic | 2 213 / 1 384 |
| Dây route / via | 37 590 µm / 9 248 |
| Công suất tổng, nom_tt_025C_1v80 | 0.536 mW (internal 0.416, switching 0.120, leakage 0.000008); các corner khác ở bảng công suất bên dưới |
| IR drop xấu nhất | 0.049 mV |

| Loại cell | Số lượng | Diện tích (µm²) |
|---|---|---|
| Logic tổ hợp | 667 | 6 194.7 |
| Flip-flop | 181 | 4 270.4 |
| Fill | 829 | 2 376.0 |
| Buffer sửa timing (gồm 149 buffer hold) | 214 | 2 083.3 |
| Buffer clock (CTS) | 64 | 1 158.6 |
| Tap | 225 | 281.5 |
| Inverter / buffer / antenna diode | 23 / 7 / 3 | 86.3 / 35.0 / 7.5 |

So với sau tổng hợp: Yosys (`flow_sta_layout/synth/synth.tcl`, corner tt, cùng danh sách `dont_use` với LibreLane) cho **10 687.8 µm²**, 181 FF. Layout tăng khoảng 3 430 µm² so với số này, chủ yếu do buffer sửa timing và hold (2 083.3 µm²), buffer clock (1 158.6 µm²) và tap (281.5 µm²). Diện tích flip-flop sau tổng hợp và sau layout trùng nhau (4 270.4 µm²).

Công suất theo corner (mW), từ `report_power` của bước `55-openroad-stapostpnr`, có SPEF sau route:

| Corner | Internal | Switching | Leakage | Tổng |
|---|---|---|---|---|
| max_ss_100C_1v60 | 0.331 | 0.097 | 0.008774 | 0.437 |
| nom_ss_100C_1v60 | 0.331 | 0.093 | 0.008774 | 0.433 |
| min_ss_100C_1v60 | 0.331 | 0.089 | 0.008774 | 0.428 |
| max_tt_025C_1v80 | 0.416 | 0.126 | 0.000008 | 0.542 |
| **nom_tt_025C_1v80** | 0.416 | 0.120 | 0.000008 | **0.536** (điển hình) |
| min_tt_025C_1v80 | 0.416 | 0.114 | 0.000008 | 0.530 |
| max_ff_n40C_1v95 | 0.479 | 0.150 | 0.000020 | **0.629** (lớn nhất) |
| nom_ff_n40C_1v95 | 0.479 | 0.143 | 0.000020 | 0.622 |
| min_ff_n40C_1v95 | 0.479 | 0.136 | 0.000020 | 0.615 |

Ghi chú:
- `power__total` = 0.629 mW trong `metrics.json` là giá trị lớn nhất trong 9 corner (max_ff), không phải giá trị ở tt.
- Activity là mặc định của OpenSTA (vectorless, không đọc VCD/SAIF), nên đây là số ước lượng, không phải công suất khi chạy test thật.
- Ở nom_tt: clock 53.0 %, flip-flop 37.8 %, tổ hợp 9.2 %.
- Leakage lớn nhất ở ss (100 °C), nhưng vẫn nhỏ hơn 2 % tổng công suất.

## 5. Kiểm tra vật lý và tương đương

| Kiểm tra | Kết quả |
|---|---|
| Route DRC (OpenROAD) | 0 |
| Magic DRC | 0 |
| KLayout DRC | chưa chạy (xem mục 7.3) |
| LVS (Netgen) | 0 lỗi: thiết bị, net và chân đều khớp |
| Antenna | 0 net, 0 chân vi phạm (3 diode được chèn) |
| Max cap | 0 vi phạm |
| LEC RTL ↔ netlist sau layout (eqy) | `LEC PASS`, 70 partition chứng minh, `eqy rc=0` |

## 6. GLS sau layout

Nguồn: branch `luong-son-tung`, commit `93631c5` ("Add Reports for Public GLS Tb"), thư mục `flow_sta_layout/gls/` (`README.md`, `run_q25.sh`, `run_all_q25.sh`, `reports/2026-12-04_*.csv`).

### 6.1 Netlist dùng cho GLS: layout riêng của `apb_uart`

Testbench `pub_hid_tb/` (20 test công khai P, 108 test hidden H) nối vào cổng APB của `apb_uart`, không nối được vào top TT. Vì vậy nhóm harden riêng `apb_uart` (`make harden_apb`, `flow_sta_layout/librelane_apb_uart/config.json`) chỉ để lấy netlist và SDF. Layout này **không được tape-out**.

Run `librelane_apb_uart/runs/RUN_2026-12-04_10-05-28`, commit `3ac9584` (cùng `src/` với `main`), clock 40 ns, `base.sdc` mặc định:

| Hạng mục | `apb_uart` (cho GLS) | `tt_um_hust_apb_uart` (tape-out, mục 3–5) |
|---|---|---|
| Die | 157.14 × 167.86 µm (`FP_CORE_UTIL 40`) | 161.00 × 111.52 µm (tile 1×1) |
| Diện tích cell, không tính fill | 11 010.6 µm² (1 253 cell) | 14 117.3 µm² (1 384 cell) |
| Flip-flop | 126 (3 015.4 µm²) | 181 (4 270.4 µm²), thêm `spi2apb` |
| Utilization | 52.4 % | 85.6 % |
| Setup WS ss / tt / ff (ns) | 13.131 / 18.717 / 20.674 | 21.998 / 22.872 / 23.191 |
| Hold WS xấu nhất (ns) | 0.107 (ff) | 0.112 (ff) |
| Buffer hold | 80 | 149 |
| Max slew / fanout / cap | 88 (chỉ ở max_ss) / 1 / 0 | 179 / 1 / 0 |
| Magic DRC / KLayout DRC / LVS / antenna | 0 / 0 / 0 / 0 | 0 / chưa chạy / 0 / 0 |
| Công suất nom_tt (activity mặc định) | 0.307 mW | 0.536 mW |

- Setup của `apb_uart` thấp hơn vì đường critical là đường tổ hợp vào-ra `paddr[3]` → `pslverr` (ở max_ss), chịu cả input lẫn output delay. Top TT không có đường này vì APB nằm sau `spi2apb`. Cả hai đều dư nhiều.
- Vi phạm slew ở `apb_uart` có cùng nguyên nhân với top TT (mục 7.1): các buffer `fanout*` cũng là `clkdlybuf4s25_1`, ví dụ `fanout96`, `fanout91`.
- Run này bật KLayout DRC (khác template TT) và ra 0 lỗi. Đây là số của layout `apb_uart`, không thay được KLayout DRC của top TT.
- Run `RUN_2026-12-05_09-02-54` trong cùng thư mục chưa chạy xong (không có `final/`), không dùng trong báo cáo.

### 6.2 Kết quả GLS (Questa FSE 25.1, seed 1, ngày 2026-12-04)

Netlist `apb_uart.nl.v` và SDF `nom_{tt,ss,ff}` từ run ở mục 6.1. Cell sky130 chạy có khối `specify` (không đặt `FUNCTIONAL`), annotate SDF vào `/tb_top/dut`.

| Corner (SDF) | Public (20 test P) | Hidden (108 test H) |
|---|---|---|
| nom_tt_025C_1v80 | **20/20 PASS** | 22/108 PASS (H1.01–H1.12, H2.01–H2.10), đã dừng, chưa chạy hết |
| nom_ss_100C_1v60 | **20/20 PASS** | chưa chạy |
| nom_ff_n40C_1v95 | **20/20 PASS** | chưa chạy |

Mỗi test chỉ được tính PASS khi đồng thời: testbench báo `PASS` và `errors=0`, không có `** Fatal`, không có thông báo vi phạm timing (`$setup`, `$hold`, `$setuphold`, `$recovery`, `$removal`, `$width`, `$period`), và không có lỗi annotate SDF. Tất cả test đã chạy đều có `errors_tb = 0`, `timing_viol = 0`, `sdf_err = 0`.

Thời gian mô phỏng dài nhất: P7.1 (211–281 s) và P2.2 (111–156 s) mỗi corner. Ước tính chạy đủ 108 test hidden mất khoảng 21–47 giờ mỗi corner trên máy đã chạy.

### 6.3 Giới hạn của kết quả GLS

- **Tắt timing check ở 2 FF đồng bộ tầng 1** (`_1240_`, `_1242_`, có Q nối `*meta_q`). Đây là FF đầu của `sync_2ff`, nhận tín hiệu bất đồng bộ từ ngoài, nên vi phạm setup/hold ở đó là bình thường và được tầng 2 xử lý.
- **Bộ lọc vi phạm timing chưa được thử bằng một vi phạm cố ý.** Chưa chứng minh được rằng nếu có vi phạm thì script sẽ bắt được.
- SDF còn cảnh báo `vsim-SDF-16107` và `vsim-SDF-3438` (cảnh báo, không phải lỗi annotate).
- Chạy với `-nocvg`, không thu functional coverage.
- Chỉ dùng SDF corner `nom`, chưa chạy với SDF `min`/`max`.
- GLS chạy trên top `apb_uart`, không phải top tape-out. Top TT có thể kiểm bằng `test/` (cocotb, `GATES=yes`) nhưng **chưa chạy**.

## 7. Vấn đề cần lưu ý

### 7.1 Max slew: 179 vi phạm, chỉ ở corner ss

| Corner | max | nom | min |
|---|---|---|---|
| ss_100C_1v60 | 179 | 139 | 121 |
| tt_025C_1v80 | 0 | 0 | 0 |
| ff_n40C_1v95 | 0 | 0 | 0 |

- **Vị trí:** slew xấu nhất là 1.05 ns (slack −0.30 ns), tại các chân `B1/C` của cụm `_1096_`…`_1128_`. Các chân này được kéo bởi net `_0531_` qua buffer `fanout9`. `_0531_` là tín hiệu nạp lại 0 cho counter `cnt_q[11:0]` của `u_core.u_baud_tx` (ghép từ `baud_clr` của TX và nhánh tick), kéo logic next-state của 11 bit counter.
- **Nguồn của giới hạn 0.75 ns:** `MAX_TRANSITION_CONSTRAINT 0.75` nằm trong `sky130A/libs.tech/openlane/sky130_fd_sc_hd/config.tcl`. Đây là cấu hình flow do open_pdks viết sẵn cho OpenLane/LibreLane, không phải quy định của foundry. Thư viện cell của SkyWater có `max_transition` khoảng 1.44–1.5 ns (vài chân 1.0 ns), là biên của bảng đặc tính hoá. Mức 0.75 ns chừa độ dư khoảng 50 % cho sai số parasitic, công suất ngắn mạch và nhiễu. Template TT không đổi giá trị này.
- **Nguyên nhân** (lần theo từng bước trong `runs/wokwi`):
  1. Resizer chọn `clkdlybuf4s25_1`, một cell delay yếu, cho cả 42 buffer `fanout*` và 6 buffer `input*`. `fanout9` là một trong số đó và kéo 10 tải.
  2. Slew chỉ được sửa một lần, ở bước `32-openroad-repairdesignpostgpl`, với điện dung dây ước lượng sau placement. Khi đó slew tại `fanout9/X` ở tt chỉ 0.31 ns. `RUN_POST_GRT_DESIGN_REPAIR` mặc định tắt, nên sau global route và detailed route không còn bước nào sửa lại.
  3. Các bước STA giữa flow (`stamidpnr`) chỉ báo số ở corner tt, nên báo 0 vi phạm. Vi phạm chỉ lộ ra ở `55-openroad-stapostpnr`, khi có SPEF sau route và corner ss.
  - Bản trước của báo cáo ghi rằng resizer chỉ sửa ở `DEFAULT_CORNER`. Điều đó không đúng: `RSZ_CORNERS` để trống thì LibreLane dùng cả 9 corner STA.
- **Mức độ:** 1.05 ns vẫn nằm trong vùng thư viện đã đặc tính hoá. Timing ở trên đã tính với slew thật này và còn dư 22 ns. Spec và precheck của TT đều không xét slew. Tuy vậy, bước 6 trong `flow_sta_layout/README.md` yêu cầu `drv.rpt` rỗng, và `make metrics` đang báo FAIL ở mục này.
- **Hướng sửa (chưa làm):**
  1. *Đề xuất:* thêm vào `src/config.json`:
     ```json
     "EXTRA_EXCLUDED_CELLS": ["sky130_fd_sc_hd__clkdlybuf4s25_*"],
     "RUN_POST_GRT_DESIGN_REPAIR": 1
     ```
     - `EXTRA_EXCLUDED_CELLS` được gộp với danh sách loại trừ của PDK. Resizer sẽ phải dùng `buf_*`. Không ảnh hưởng hold, vì 149 buffer hold đều là `dlygate4sd3_1`.
     - `RUN_POST_GRT_DESIGN_REPAIR` thêm bước `OpenROAD.RepairDesignPostGRT`, sửa slew/cap với điện dung sau global route ở mọi corner (độ dư `GRT_DESIGN_REPAIR_MAX_SLEW_PCT = 10 %`). LibreLane ghi khoá này là thử nghiệm, có thể làm flow chạy lâu hơn.
  2. *Dự phòng:* tăng `DESIGN_REPAIR_MAX_SLEW_PCT` lên khoảng 40–50. Cách này chỉ thêm độ dư, vẫn để cell delay kéo tải.
  3. *Không đề xuất:* nới `MAX_TRANSITION_CONSTRAINT` (chỉ làm vi phạm biến mất trên báo cáo), hoặc nhân bản tín hiệu `_0531_` trong RTL. Yosys sẽ gộp các bản giống nhau trừ khi gắn `(* keep *)`, và cách này tốn thêm cell trong khi không bỏ được cell delay yếu.
  - Sau khi sửa phải harden lại, kiểm tra hold ở ff/min và utilization.

### 7.2 Max fanout: 1 vi phạm ở gốc cây clock

`clkbuf_0_clk/X` (`clkbuf_16`) kéo thẳng 16 `clkbuf_8` (`clknet_4_*`), vượt giới hạn `MAX_FANOUT_CONSTRAINT = 10`. CTS dựng cây có 16 nhánh ở tầng 4, rồi bước hậu xử lý bỏ các tầng trung gian. Skew, slew và timing của clock vẫn đạt (mục 3), và tải vẫn nằm trong `max_capacitance` của `clkbuf_16`.

- **Nguồn của giới hạn:** cùng file `config.tcl` của open_pdks (`MAX_FANOUT_CONSTRAINT 10`). LibreLane `scripts/base.sdc` chuyển thành `set_max_fanout 10 [current_design]`, nên áp cho cả net clock. Thư viện cell không có giới hạn fanout. CTS tối ưu theo skew và slew, không xét fanout.
- **Hướng xử lý:** đề xuất chấp nhận và giải thích. Nếu bắt buộc về 0, có thể thử `"CTS_DISABLE_POST_PROCESSING": 1` để giữ tầng trung gian. Cách này thêm vài buffer clock, trong khi clock đang chiếm 53 % công suất. Một cách khác là chỉnh `CTS_SINK_CLUSTERING_SIZE` / `CTS_SINK_CLUSTERING_MAX_DIAMETER`, nhưng kết quả khó đoán.

### 7.3 KLayout DRC chưa có số liệu

Template TT đặt `RUN_KLAYOUT_DRC: 0` để tiết kiệm thời gian, và ghi chú không sửa phần này. Precheck của TT (`tt/precheck/precheck.py`) chạy `KLayout FEOL`, `KLayout BEOL` và `KLayout offgrid` cho sky130. Job `precheck` trong `.github/workflows/gds.yaml` cũng chạy các bước này, nên khi Actions xanh sẽ có số KLayout DRC = 0. Có thể chạy precheck ở máy trước khi push.

### 7.4 Placement đã chạm trần mật độ

LibreLane cảnh báo `GPL-0302: Target density 0.6000 is too low for the available free area` và tự nâng lên 0.77. Nghĩa là giá trị `PL_TARGET_DENSITY_PCT: 60` trong config không còn tác dụng. Utilization 85.6 % khá cao, nên resizer ít chỗ chèn buffer, và nếu thêm logic thì khó route.

### 7.5 Các cảnh báo khác, không ảnh hưởng kết quả

- `RSZ-0020: found 2 floating nets`: đó là `VGND` và `VPWR`, trước khi tạo lưới nguồn. LVS vẫn khớp.
- `PNR_SDC_FILE` / `SIGNOFF_SDC_FILE` không khai báo, nên LibreLane dùng `base.sdc` mặc định. Ràng buộc giống `constraints/tt_wrapper.sdc`, và STA của nhóm ra cùng số.
- `DRT-0349` (LEF58_ENCLOSURE), `VSRC_LOC_FILES` của IR drop, và checker dây dài bị bỏ qua: đều là cảnh báo chung của TT/sky130.

### 7.6 Chân `tx_done` là tín hiệu giải mã tổ hợp

`tx_done = (state_q == S_IDLE)` trong `src/uart_tx.v` đi thẳng ra `uo_out[3]`. Hai chuyển trạng thái đổi nhiều bit cùng lúc, `S_WAIT_CTS 001 → S_START 010` và `S_DATA 011 → S_PARITY 100`, có thể tạo xung `000` thoáng qua trên chân này. STA đạt setup/hold không loại trừ khả năng đó. Trong chip, mọi chỗ dùng `tx_done` đều đồng bộ nên không ảnh hưởng. Chân ra chỉ đúng khi lấy mẫu đồng bộ theo `clk`. Comment "glitch-free" ở `src/uart_tx.v:33` mạnh hơn điều RTL bảo đảm. Nếu cần chân sạch glitch, phải thêm 1 FF (khoảng 21–26 µm²) rồi harden lại.

### 7.7 Trạng thái mã nguồn của run

Lần harden ngày 2026-12-03 chạy trên commit `5c1eef3` (`runs/wokwi/final/commit_id.json`), đã gồm phần đổi cấu trúc sang template TT (`rtl/` → `src/`). RTL không đổi so với `2fb7215`, chỉ đổi đường dẫn. `src/` và `info.yaml` cũng không đổi từ `5c1eef3` tới `main` hiện tại (`30bc7f2`), nên số liệu trong báo cáo này là kết quả của `main`.

## 8. Câu hỏi cho thầy và các anh chị

1. Khi chấm phần synth, STA và layout, bộ file của ban chấm (script tổng hợp, SDC, cấu hình LibreLane) là bản cho thiết kế có I2C hay không có I2C?
2. Vi phạm slew ở corner ss (1.05 ns, trên giới hạn flow 0.75 ns nhưng dưới khoảng 1.5 ns của thư viện) có cần sửa để sign-off không, hay chỉ cần giải thích trong báo cáo? Nếu sửa, hướng đề xuất ở mục 7.1 có được chấp nhận không?
3. Fanout 16 ở gốc cây clock (`clkbuf_0_clk`) có cần xử lý, hay chấp nhận như kết quả của CTS?
4. Nếu phải sửa câu 2 hoặc 3, nhóm có được thêm khoá vào `src/config.json` không, khi yêu cầu là dùng "LibreLane cấu hình chung"?
5. KLayout DRC: lấy kết quả từ precheck TT (Actions) có được tính cho mục "DRC KLayout = 0" không?
6. Utilization 85.6 % trên tile 1×1 (LibreLane đã tự nâng mật độ placement từ 60 % lên 77 %) có ổn không, nhất là nếu sau này thêm DFT (scan)?

## 9. Cách tái lập

```bash
nix-shell ~/librelane/shell.nix
export PDK_ROOT=$HOME/.ciel
cd flow_sta_layout
make all         # lint, synth, sta_all, lec_syn (mục 2); thêm TOP=apb_uart cho top GLS
make harden      # LibreLane qua tt_tool, kết quả ở ../runs/wokwi/final/
make signoff     # sta_post + lec_pnr + metrics
```

| Thành phần | Phiên bản / đường dẫn |
|---|---|
| LibreLane | 3.0.14 (nix-shell) |
| PDK | sky130A, ciel `8afc8346a57fe1ab7934ba5a6056ea8b4307` |
| tt-support-tools | `main` @ `76fd03a5` |
| Config | `src/config.json` |
| Số liệu gốc (top TT) | `runs/wokwi/final/metrics.json`, `flow_sta_layout/out/tt_um_hust_apb_uart/{sta/post_*,lec/pnr,metrics.md}` |
| Layout cho GLS | `flow_sta_layout/librelane_apb_uart/runs/RUN_2026-12-04_10-05-28/final/` (`make harden_apb`) |
| GLS | branch `luong-son-tung` @ `93631c5`: `flow_sta_layout/gls/` (`PKG=<gói netlist> bash run_all_q25.sh`, Questa FSE 25.1) |
