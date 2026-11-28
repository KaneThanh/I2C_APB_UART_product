# Bộ test đội (D1.01–D7.04) trên khung của thầy

Thư mục này là bản sao `apb-uart-sinh-vien/public-tests` (khung, 20 test P) cộng thêm 108 test của đội, mã `D<nhóm>.<số>`. Bộ D được viết **tương đương** bộ chấm ẩn H (108 test, 7 nhóm G1–G7 với số test 12/10/30/36/8/8/4 như `HD-testplan-testbench.html`), vì bộ H mã hoá không chạy được trên máy này (QuestaSim 10.7c báo lỗi cú pháp trong vùng protected, bản 2024.3 Intel Starter thiếu licence). Bộ D **không phải** bộ H gốc: nội dung từng test H không đọc được; bộ D dựng theo mô tả nhóm, `tb/tests/h_lib.sv` của thầy và spec. Chỗ spec chưa chắc ghi `ASSUMPTION` ở đầu tệp test.

Không có tệp nào của khung bị sửa ngoài `tb/tests_pkg.sv` (thêm `include` và dòng `case`). Tệp mới: `tb/tests/d_lib.sv` (tiện ích), `tb/tests/t_d*.sv` (108 test), `suites/doi.txt`, `suites/doi_g1.txt` … `doi_g7.txt`, `suites/all.txt` (P + D), `regress_win.sh`. Đã bỏ `sta/`, `hidden-enc/`, `files_hidden.f` khỏi bản sao (vẫn còn trong `../apb-uart-sinh-vien/`).

## Chạy

Thư mục có hai bản: `doi-tests/` trong workspace testplan (bản gốc để sửa) và `tb_doi/` trong repo thiết kế `i2c-apb-uart` (bản copy, nằm cạnh `rtl/`). RTL mặc định là `../rtl/*.v` khi chạy trong repo, `../APB_UART_Git/i2c-apb-uart/rtl/*.v` khi chạy trong workspace.

Linux có Questa và make (như README gốc bên dưới), trong repo:

```bash
make regress SUITE=doi SEEDS="1 7 2026"
```

Windows (Git Bash, QuestaSim 10.7c, không có make), từ `doi-tests/`:

```bash
bash regress_win.sh doi 1 run_win          # 108 test D, seed 1
bash regress_win.sh doi_g3 7 run_win       # chỉ nhóm G3, seed 7
bash regress_win.sh doi 1 run_stub tb/stub/apb_uart.v   # tự kiểm: mọi test phải FAIL
```

## Kết quả 2026-11-28 (QuestaSim 10.7c, seed 1, RTL `luong-son-tung` commit `51a7645`)

Bảng kết quả từng test: `reports/2026-11-28_doi_seed1_summary.csv` (108 test D) và `reports/2026-11-21_public_seed{1,7,2026}_summary.csv` (20 test P).

- RTL nhóm: **99/108 PASS**. 9 FAIL đều do RTL, dữ liệu UART trên tx và RXDATA đúng ở mọi test.
- Stub rỗng `tb/stub/apb_uart.v`: 38/38 test của G1, G2, G5, G6 FAIL như yêu cầu; G3, G4, G7 chưa chạy trên stub.
- 20 test P vẫn PASS với seed 1, 7, 2026.

### Lỗi RTL bộ D phát hiện (chưa sửa trong `rtl/`)

1. **`rts_n` trễ `rx_done` 1 chu kỳ** (spec 6.4; assertion `ap_rts_eq` của khung thầy; D4.19, D4.31, D4.35, D5.06, D5.07, D7.01, D7.03, D7.04). `rtl/uart_regs.v:106`: `rts_n_q <= cfg_q[6] | rx_done_q | srst_q | soft_rst_wr;` lấy `rx_done_q` của chu kỳ trước, nên ở chu kỳ `rx_done` vừa lên 1 thì `rts_n` vẫn 0. Lần đọc STAT rơi đúng chu kỳ đó thấy `rx_done = 1`, `rts_n = 0` → vi phạm. Xảy ra tuỳ pha giữa lệnh đọc và khung, nên số vi phạm đổi theo seed; bộ H dùng seed riêng sẽ gặp. Hướng sửa: tính `rts_n_q` từ giá trị **kế tiếp** của `rx_done_q` và `cfg_q[6]` (cùng biểu thức gán cho `rx_done_q`), để `rts_n` đổi ở cùng sườn với `rx_done`.
2. **Có 1 chu kỳ `rx_busy = 0` và `rx_done = 0` ở cuối khung nhận** (SI-08 trong `h_lib.sv::rx_done_timing`: lần đọc ngay trước lần thấy `rx_done = 1` phải có `rx_busy = 1`; D4.31). `rtl/uart_rx.v:118` hạ `busy_q` cùng sườn phát xung `valid_q`, còn `rx_done_q` trong `uart_regs` lên ở sườn sau. Hướng sửa: giữ `busy_q = 1` thêm một chu kỳ (hạ khi `valid_q = 1`), hoặc đặt `rx_done_q` cùng sườn với việc hạ `busy_q`.
3. **E3 khi ghi TXDATA với `pstrb[0] = 0`** (spec 5.2; D2.04). `rtl/uart_regs.v:45`: `(sel_txdata & (|pstrb))`. Đặc tả 1.1 trong workspace ghi E3 khi `pstrb ≠ 0`, nhưng khung của thầy theo đặc tả 1.2 (SI-04 trong `reg_model.sv`, bảng bước 1 của HD: "Ghi TXDATA có pstrb[0] = 1 khi tx_done = 0") chỉ báo E3 khi `pstrb[0] = 1`. Hướng sửa nếu theo bản 1.2: `(sel_txdata & pstrb[0])`.

## Danh sách test

| Mã | Mục spec và nội dung | Kết quả seed 1 |
|---|---|---|
| D1.01 | spec mục 2 (REQ-IO-02): output trong và sau reset với độ dài reset 1, 3, 10 chu kỳ, kể cả khi trước đó irq = 1, rts_n = 1. | PASS |
| D1.02 | spec mục 2, 4: reset không đồng bộ giữa lúc TX đang phát và RXDATA đang giữ byte chưa đọc. | PASS |
| D1.03 | spec 4.1, 5.1: TXDATA[7:0] đọc ghi được, bit [31:8] là rfu đọc 0. | PASS |
| D1.04 | spec 4.2: CFG[6:0] đọc ghi được, [31:7] rfu đọc 0; STAT[5:4] là bản sao CFG[6:5]. | PASS |
| D1.05 | spec 4.3, 5.2 E5: BAUD[15:0] đọc ghi được, [31:16] rfu; giá trị có div_int = 0 bị từ chối. | PASS |
| D1.06 | spec 4.6: IER[2:0] đọc ghi được, [31:3] rfu đọc 0. | PASS |
| D1.07 | spec 4.4: CTRL luôn đọc 0; start_tx cần pwdata[0] = 1 và pstrb[0] = 1, soft_rst cần pwdata[8] = 1 và pstrb[1] = 1. | PASS |
| D1.08 | spec 4.1, 5.1: đọc mọi thanh ghi với 16 giá trị pstrb (lệnh đọc bỏ qua pstrb), pslverr = 0. | PASS |
| D1.09 | spec 5.1: ghi theo 16 tổ hợp pstrb cho TXDATA, CFG, BAUD, IER. | PASS |
| D1.10 | spec 4, 5.1, 5.2: 400 giao dịch ngẫu nhiên liền nhau (không idle) tới thanh ghi hợp lệ và địa chỉ sai. | PASS |
| D1.11 | spec 5.1: giao dịch APB có pha setup dài 1–3 chu kỳ và idle ngẫu nhiên 0–5 chu kỳ. | PASS |
| D1.12 | spec mục 2 (REQ-IO-02), 5.2: reset không đồng bộ giữa pha truy cập của lệnh ghi lỗi (0x020) và của lệnh ghi IER hợp lệ. | PASS |
| D2.01 | spec 5.2 E1: mọi địa chỉ không căn 4 byte trong 0x000–0x01B, 0x01C, 0x020–0xFFF ngẫu nhiên và biên. | PASS |
| D2.02 | spec 5.2 E1, E2 (SI-20): lỗi địa chỉ và ghi thanh ghi chỉ đọc vẫn báo khi pstrb = 0000. | PASS |
| D2.03 | spec 5.2 E2: ghi RXDATA và STAT với 15 giá trị pstrb ≠ 0 khi RXDATA đang giữ byte chưa đọc. | PASS |
| D2.04 | spec 5.2 E3 (SI-04): ghi TXDATA khi tx_done = 0 với 16 giá trị pstrb; E3 chỉ khi pstrb[0] = 1. | FAIL (E3 TXDATA) |
| D2.05 | spec 5.2 E3, REQ-ERR-12: ghi CTRL.start_tx khi tx_done = 0, cả lúc đang phát và lúc chờ cts_n. | PASS |
| D2.06 | spec 5.2 E4: ghi CFG với 16 giá trị pstrb khi tx_done = 0 và khi rx_busy = 1; E4 chỉ khi pstrb[0] = 1. | PASS |
| D2.07 | spec 5.2 E4 (SI-02): ghi BAUD khi tx_done = 0 hoặc rx_busy = 1; E4 khi pstrb[0] = 1 hoặc pstrb[1] = 1. | PASS |
| D2.08 | spec 5.2 E5 (SI-03): 64 lệnh ghi BAUD ngẫu nhiên khi rảnh, một nửa có div_int sau khi ghép lane = 0. | PASS |
| D2.09 | spec 5.2: nhiều loại lỗi xen kẽ khi đang phát (E1, E2, E3, E4, ghi BAUD = 0) và một lệnh hợp lệ (IER). | PASS |
| D2.10 | spec 5.2: 150 giao dịch ngẫu nhiên trong lúc TX đang phát ở 2 400 baud (E3, E4 theo tx_done = 0). | PASS |
| D3.01 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 2 400 baud, 1 mẫu mỗi dạng (0x55). | PASS |
| D3.02 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 4 800 baud, 1 mẫu mỗi dạng. | PASS |
| D3.03 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 9 600 baud, 2 mẫu mỗi dạng (0x55 và ngẫu nhiên). | PASS |
| D3.04 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 19 200 baud, 2 mẫu mỗi dạng. | PASS |
| D3.05 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 38 400 baud, 3 mẫu mỗi dạng. | PASS |
| D3.06 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 57 600 baud, 3 mẫu mỗi dạng. | PASS |
| D3.07 | spec 4.3, 6.1: bộ phát 24 dạng khung ở 115 200 baud, 4 mẫu mỗi dạng. | PASS |
| D3.08 | spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 230 400 baud. ASSUMPTION: cùng dung sai ±1,0 % như 7 tốc độ bắt buộc. | PASS |
| D3.09 | spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 460 800 baud. ASSUMPTION: dung sai ±1,0 % cộng lượng tử pclk. | PASS |
| D3.10 | spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 921 600 baud. ASSUMPTION: dung sai ±1,0 % cộng lượng tử pclk. | PASS |
| D3.11 | spec 6.3 (REQ-TX-05, REQ-TX-06): thời điểm tx_done với 5N1 ở 115 200 baud. | PASS |
| D3.12 | spec 6.3: thời điểm tx_done với 8E2 ở 115 200 baud. | PASS |
| D3.13 | spec 6.3: thời điểm tx_done với 7O1 ở 9 600 baud. | PASS |
| D3.14 | spec 6.3: thời điểm tx_done với 6N2 ở 57 600 baud và 8N2 ở 2 400 baud. | PASS |
| D3.15 | spec 6.1, REQ-TX-07: 20 ký tự phát liên tiếp (start_tx ngay khi tx_done = 1) ở 115 200 baud 8N1. | PASS |
| D3.16 | spec 4.4 (REQ-TX-02, REQ-TX-03): start_tx thiếu điều kiện không phát; CTRL đọc 0 ngay sau start_tx. | PASS |
| D3.17 | spec 6.3 (REQ-TX-08): start_tx khi cts_n = 1 thì chờ; ở 9 600, 57 600, 115 200 baud với thời gian chờ ngẫu nhiên. | PASS |
| D3.18 | spec 6.3 (REQ-TX-09): cts_n lên 1 ở vị trí ngẫu nhiên giữa khung thì khung vẫn phát đủ; 10 khung ở 115 200 baud. | PASS |
| D3.19 | spec 5.2, REQ-ERR-12: khi đang chờ cts_n (tx_done = 0), E3 và E4 vẫn áp dụng; khung chờ không đổi. | PASS |
| D3.20 | spec 4.2, REQ-TX-10: tx_dis = 1 thì start_tx không tạo khung, tx = 1, pslverr = 0; tx_dis = 0 phát bình thường. | PASS |
| D3.21 | spec 4.2, 4.5: STAT.tx_dis, STAT.rx_dis là bản sao CFG[5], CFG[6]; rts_n = rx_dis khi rx_done = 0. | PASS |
| D3.22 | spec 6.1: parity chẵn và lẻ tính trên đúng 5 bit, đủ 32 giá trị với 5E1 và 5O1 ở 115 200 baud; bit [7:5] của TXDATA bị bỏ. | PASS |
| D3.23 | spec 6.1: đủ 256 giá trị dữ liệu với 8E1 ở 115 200 baud. | PASS |
| D3.24 | spec 4.3: đổi BAUD giữa các khung qua đủ 7 tốc độ bắt buộc, mỗi lần dạng khung ngẫu nhiên; 14 khung. | PASS |
| D3.25 | spec 6: phát và nhận đồng thời 20 ký tự mỗi chiều ở 57 600 baud 8O2. | PASS |
| D3.26 | spec 6.5: soft_rst giữa khung đang phát ở 3 vị trí (0,5; 4,5; 9,5 bit) với 8E2 ở 9 600 baud. | PASS |
| D3.27 | spec 6.1: không có khung giả trên tx khi chỉ đổi cấu hình và TXDATA mà không ghi start_tx. | PASS |
| D3.28 | spec 4.1, 6.1: start_tx phát giá trị TXDATA mới nhất; ghi lane không phải lane 0 không đổi TXDATA. | PASS |
| D3.29 | spec 6.3: thời điểm tx_done với 5E1 ở 19 200 baud và 6O2 ở 38 400 baud. | PASS |
| D3.30 | spec 4.3, 6.1: 30 khung với dạng khung và tốc độ ngẫu nhiên trong 19 200–115 200 baud. | PASS |
| D4.01 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 2 400 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.02 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 2 400 baud, bên phát lệch δ = 0. | PASS |
| D4.03 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 2 400 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.04 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 4 800 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.05 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 4 800 baud, bên phát lệch δ = 0. | PASS |
| D4.06 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 4 800 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.07 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 9 600 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.08 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 9 600 baud, bên phát lệch δ = 0. | PASS |
| D4.09 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 9 600 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.10 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 19 200 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.11 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 19 200 baud, bên phát lệch δ = 0. | PASS |
| D4.12 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 19 200 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.13 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 38 400 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.14 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 38 400 baud, bên phát lệch δ = 0. | PASS |
| D4.15 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 38 400 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.16 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 57 600 baud, bên phát lệch δ = −2,0 %. | PASS |
| D4.17 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 57 600 baud, bên phát lệch δ = 0. | PASS |
| D4.18 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 57 600 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.19 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 115 200 baud, bên phát lệch δ = −2,0 %. | FAIL (rts_n) |
| D4.20 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 115 200 baud, bên phát lệch δ = 0. | PASS |
| D4.21 | spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 115 200 baud, bên phát lệch δ = +2,0 %. | PASS |
| D4.22 | spec 6.2 (REQ-RX-12, cộng điểm F4): bộ thu 24 dạng khung ở 115 200 baud, bên phát nhanh δ = +3,0 %. | PASS |
| D4.23 | spec 6.2 (REQ-RX-12, cộng điểm F4): bộ thu 24 dạng khung ở 115 200 baud, bên phát chậm δ = −3,0 %. | PASS |
| D4.24 | spec 4.3, 6.2 (tốc độ cộng điểm): bộ thu 24 dạng khung ở 230 400 baud, δ = 0. ASSUMPTION: tốc độ cộng điểm. | PASS |
| D4.25 | spec 6.2 (REQ-RX-05): xung thấp ngắn hơn 0,4 bit không tạo khung, ở 9 600, 57 600, 115 200 baud. | PASS |
| D4.26 | spec 6.2: xung 0,39 bit rồi khung thật bắt đầu sau 0,5 bit nghỉ vẫn được nhận. ASSUMPTION: bộ thu bỏ xung ở mẫu giữa | PASS |
| D4.27 | spec 6.2: parity_err với 5–8 bit dữ liệu, parity chẵn và lẻ; dữ liệu vẫn vào RXDATA; khung đúng tiếp theo xoá cờ. | PASS |
| D4.28 | spec 6.2: frame_err khi stop bit thứ nhất = 0 (12 dạng 1 stop) và khi stop bit thứ hai = 0 (12 dạng 2 stop). | PASS |
| D4.29 | spec 6.2: sai parity và sai stop cùng một khung: parity_err = 1 và frame_err = 1. | PASS |
| D4.30 | spec 4.2 (REQ-RX-14, REQ-FC-03): rx_dis = 1 thì khung trên rx không được nhận, rts_n = 1; rx_dis = 0 nhận bình thường. | PASS |
| D4.31 | spec 6.2 (REQ-RX-06, SI-08): thời điểm rx_done và rx_busy với 5N1, 8E2 ở 115 200 baud, 7O1 ở 9 600 baud, 6E2 ở 57 600 baud. | FAIL (rts_n, rx_busy) |
| D4.32 | spec 4.5 (REQ-RX-07): rx_busy = 1 trong lúc nhận khung, 0 khi rảnh; rx_done chỉ lên sau stop bit. | PASS |
| D4.33 | spec 6.2 (REQ-RX-02): với N < 8, RXDATA[7:N] = 0 kể cả khi bên ngoài gửi toàn 1. | PASS |
| D4.34 | spec 4.1, REQ-RX-10 (ASSUMPTION: quyết định nhóm 11/11): đọc RXDATA khi rx_done = 0 không lỗi, trả byte nhận gần nhất, | PASS |
| D4.35 | spec 6.2 (REQ-RX-13): chùm 50 khung liền nhau 8N1 bên phát nhanh 2 % và 30 khung 8E2 bên phát chậm 2 % ở 115 200 baud. | FAIL (rts_n) |
| D4.36 | spec 6.2: 20 khung 8N1 ở 57 600 baud, trước mỗi khung một xung nhiễu 0,1–0,35 bit rồi 1 bit nghỉ. | PASS |
| D5.01 | spec 6.2: overrun khi khung thứ hai tới lúc rx_done = 1, với 8N1, 5E2, 7O1 ở 115 200 baud. | PASS |
| D5.02 | spec 6.2: bốn khung liền nhau không đọc: RXDATA vẫn giữ khung đầu, overrun = 1. | PASS |
| D5.03 | spec 6.2: overrun ở 9 600 baud 8E2 và 57 600 baud 6N1; overrun không xoá khi đọc STAT, chỉ xoá khi đọc RXDATA. | PASS |
| D5.04 | spec 6.4 (REQ-FC-01, REQ-FC-02): rts_n = 1 khi rx_done = 1, về 0 sau khi đọc RXDATA; 10 khung dạng ngẫu nhiên. | PASS |
| D5.05 | spec 6.4 (REQ-FC-01, REQ-FC-03): rts_n = rx_dis / rx_done với đủ 4 tổ hợp. | PASS |
| D5.06 | spec 6.4: thời điểm rts_n lên 1 so với rx_done (cả hai cùng nguồn). ASSUMPTION: cửa sổ [t_obs − 3T, t_obs + 2T] với t_obs là | FAIL (rts_n) |
| D5.07 | spec 6.4: luồng 30 khung có điều khiển luồng: bên ngoài chỉ phát khi rts_n = 0, CPU đọc chậm ngẫu nhiên 0–2 khung. | FAIL (rts_n) |
| D5.08 | spec 6.2: đọc RXDATA khi khung thứ hai đang nhận (rx_busy = 1) thì không overrun; khung thứ hai nhận đúng. | PASS |
| D6.01 | spec 7 (REQ-IRQ-05, -06, -07): tx_done_ie: bật khi rảnh → irq = 1; start_tx → irq = 0; hết khung → irq = 1; bật sau start_tx | PASS |
| D6.02 | spec 7 (REQ-IRQ-04): rx_done_ie: irq = 1 khi nhận xong, về 0 sau khi đọc RXDATA; 3 khung. | PASS |
| D6.03 | spec 7: err_ie với từng nguồn parity_err, frame_err, overrun; khung đúng không làm irq lên khi chỉ bật err_ie. | PASS |
| D6.04 | spec 7 (REQ-IRQ-01): bảng chân lý irq với 8 giá trị IER ở 3 trạng thái: (a) rảnh; (b) rx_done = 1 có parity_err; | PASS |
| D6.05 | spec 7 (REQ-IRQ-02): irq là mức, giữ 1 tới khi điều kiện hết (không phải xung). | PASS |
| D6.06 | spec 6.5: soft_rst giữa khung đang nhận: bộ thu về rảnh, không rx_done, thanh ghi về reset; khung sau nhận đúng. | PASS |
| D6.07 | spec 6.5: soft_rst khi đang phát ở 2 400 baud và đang giữ byte nhận: CFG, BAUD, IER, TXDATA về reset; rx_done xoá; | PASS |
| D6.08 | spec 4.4, 5.2 (SI-01): ghi CTRL có cả soft_rst và start_tx: không lỗi kể cả khi tx_done = 0; reset mềm thắng, không | PASS |
| D7.01 | spec 1, 6: song công 1 000 ký tự mỗi chiều ở 115 200 baud 8N1, cts_n ngẫu nhiên, bên ngoài tuân rts_n. | FAIL (rts_n) |
| D7.02 | spec 1, 6: song công 1 000 ký tự mỗi chiều ở 57 600 baud 8E2. | PASS |
| D7.03 | spec 1, 6.2: song công 500 ký tự mỗi chiều ở 115 200 baud 7O1, 10 % khung nhận bị tiêm lỗi parity hoặc stop. | FAIL (rts_n) |
| D7.04 | spec 1, 6: song công 1 000 ký tự mỗi chiều chia 4 đợt 250 ký tự, mỗi đợt dạng khung và tốc độ (19 200–115 200) ngẫu nhiên. | FAIL (rts_n) |

---

# Khung testbench SystemVerilog cho `apb_uart` — bộ công khai (ET4030, đồ án APB-UART)

Khung testbench kiểm chứng khối `apb_uart` theo đặc tả `02-SPEC-APB-UART-DDAS.md` bản 1.2 qua cổng của khối (SystemVerilog IEEE 1800-2017, không UVM). Gói gồm khung (12 tệp), 20 test P dạng mã nguồn, 108 test H của bộ chấm phần A dạng mã hoá (`hidden-enc/`), module `apb_uart` rỗng để tự kiểm khung, và `Makefile`. Khi chấm, ban tổ chức chạy cùng bộ test H với seed riêng.

## Mục lục
1. Cấu trúc tệp
2. Chạy bằng Questa
2a. Bộ 108 test H mã hoá, độ phủ
3. Định dạng kết quả và mã thoát
4. Assertion trong `tb_checker`
5. Viết thêm test
6. Quy ước

## 1. Cấu trúc tệp

```text
public-tests/
  Makefile                 sim TEST=<mã> [SEED=n] [RTL="..."] [COV=1] [FILES_F=...]; regress SUITE=public|hidden|all [SEEDS="1 7 2026"]; cov
  files.f                  danh sách tệp SV theo thứ tự biên dịch (không chứa RTL), dùng tb/tests_pkg.sv (20 test P)
  files_hidden.f           như files.f nhưng dùng hidden-enc/tests_pkg.svp (20 test P và 108 test H)
  hidden-enc/tests_pkg.svp gói tests_pkg mã hoá IEEE 1735 (khoá Siemens), Questa giải mã khi biên dịch
  suites/public.txt        20 mã test P
  suites/hidden.txt        108 mã test H
  suites/all.txt           128 mã P và H
  sta/                     Makefile, synth.tcl, sta.tcl, tt_wrapper.sdc: tổng hợp Yosys và STA trước P&R bằng OpenSTA (HD-STA.html)
  tb/
    tb_pkg.sv              hằng địa chỉ thanh ghi, bit STAT, mặt nạ rfu, kiểu frame_cfg_t (trùng CFG[6:0]), bảng BAUD 10 tốc độ,
                           check()/check_eq()/report(), watchdog
    apb_if.sv              interface APB4 với clocking block cb (sườn lên pclk) và presetn
    uart_if.sv             interface rx, cts_n, tx, rts_n, irq (không clocking vì không đồng bộ với pclk)
    apb_master.sv          class ApbMaster: write/read/idle; tuỳ chọn idle_mode, setup_cycles, penable_extra; kiểm pready, pslverr
    reg_model.sv           class RegModel: bản sao TXDATA, CFG, BAUD, IER; dự đoán pslverr E1–E5 từ STAT quan sát được
    uart_ext_tx.sv         class UartExtTx: bên ngoài phát khung vào rx theo thời gian thực, lệch tốc độ δ, tiêm lỗi parity/stop
    uart_ext_rx.sv         class UartExtRx: theo dõi tx liên tục, giải mã khung, đo độ rộng bit trung bình
    scoreboard.sv          class Scoreboard: hàng đợi khung kỳ vọng phía RX, đối chiếu RXDATA và STAT
    coverage.sv            class Coverage: covergroup dạng khung × tốc độ, mã lỗi, nguồn irq, cấu hình × δ
    checker.sv             module tb_checker: 9 assertion cấp cổng (mục 4)
    tests_pkg.sv           tiện ích dùng chung cho test, `include các thân test, bảng mã → task, run()
    tb_top.sv              clock 25 MHz (chu kỳ 40 ns), DUT apb_uart nối theo tên cổng, hai interface, tb_checker
    tests/h_lib.sv         tiện ích cho họ test theo tốc độ, chùm khung, đo thời điểm tx_done/rx_done, song công
    tests/t_p1_1.sv …      20 thân test P (một task mỗi tệp; đầu tệp ghi mục spec, nội dung kiểm, tiêu chí đạt)
    stub/apb_uart.v        module apb_uart rỗng (mọi đầu ra 0) để tự kiểm khung: mọi test P phải FAIL trên stub
```

RTL của đội không nằm trong `files.f`; biến `RTL` của `Makefile` trỏ tới các tệp RTL. `tb_top` nối DUT theo tên đúng 16 cổng của spec mục 2. `apb_uart` của đội được phép có thêm cổng ra (spec 1.2 mục 2); các cổng đó để hở và Questa không báo cảnh báo vì `Makefile` tắt vopt-2685, vopt-2718.

## 2. Chạy bằng Questa

```bash
source ~/tools/env.sh                                   # Questa Sim-64 2025.1_2 trong PATH (đường dẫn theo máy)
cd public-tests
make sim TEST=P1.1                                      # RTL mặc định: ../rtl/*.v; kết quả ở run_P1.1_1/sim.log
make sim TEST=P3.1 SEED=7 RTL="$(ls ../my_rtl/*.v)"     # RTL ở thư mục khác, seed 7
make regress SUITE=public SEEDS="1 7 2026"              # 20 test × 3 seed → run_regress_<thời gian>_public/summary.csv
make sim TEST=P1.1 RTL=tb/stub/apb_uart.v               # tự kiểm khung: phải FAIL
```

Lệnh Questa tương đương, chạy từ `public-tests/`:

```bash
vlog -sv -mfcu -lint -quiet -work run/work -f files.f <rtl>.v
cd run && LC_ALL=C vsim -c -quiet -lib work tb_top +TEST=P1.1 +SEED=1 \
  -do "onfinish stop; run -all; quit -code [exec cat sim.status]"
```

`+TEST=<mã>` chọn test; `+SEED=<n>` đặt seed cho `$urandom` và `randomize()` (mặc định 1); dòng đầu của log in `SEED <n> TEST <mã>`. `LC_ALL=C` giữ chữ có dấu trong transcript.

## 2a. Bộ 108 test H mã hoá, độ phủ

```bash
make regress SUITE=hidden FILES_F=files_hidden.f              # 108 test H, seed 1
make regress SUITE=all    FILES_F=files_hidden.f SEEDS="1 7"   # 128 test × 2 seed
make sim TEST=H3.07 FILES_F=files_hidden.f                     # một test
make regress SUITE=hidden FILES_F=files_hidden.f RTL=tb/stub/apb_uart.v   # tự kiểm gói: mọi test FAIL
make regress SUITE=public COV=1                                # ghi cov.ucdb cho từng test
make cov                                                       # statement, branch, FSM state theo module RTL; chi tiết ở cov.txt
```

Gói mã hoá đã chạy thử ngày 19/11/2026 trên Questa Sim-64 2025.1_2, seed 1: RTL tham chiếu đạt 128/128 (281 s), module rỗng đạt 0/108, một bản RTL cài lỗi đảo parity chẵn và lẻ đạt 50/108. Phiên bản Questa khác chưa kiểm. Dòng `ERR` của test H in mục đặc tả và nội dung kiểm; mã nguồn test không đọc được.

## 3. Định dạng kết quả và mã thoát

Mỗi lần chạy in đúng một dòng kết thúc:

```text
PASS P1.1 checks=49 errors=0
FAIL P1.1 checks=49 errors=36
```

`checks` là số phép kiểm đã thực hiện, `errors` là số phép kiểm sai cộng số lần assertion vi phạm. Khi FAIL, `report()` gọi `$fatal(1)`; vì `vsim -c` trả mã 0 sau `$fatal`, `report()` ghi thêm tệp `sim.status` (0 PASS, 1 FAIL, 2 chưa kết thúc) và do-script kết thúc bằng `quit -code [exec cat sim.status]`, nên `vsim` và `make sim` trả khác 0 khi FAIL. Mã test không tồn tại cho `FAIL <mã> checks=0 errors=1`. Mỗi test có watchdog theo tốc độ baud; test quá hạn in `ERR watchdog` và FAIL.

Dòng `<thời gian> ERR <nội dung>` ghi từng phép kiểm sai kèm giá trị đọc và kỳ vọng; dòng `INFO` ghi số đo chỉ để tham khảo. Assertion vi phạm in tối đa 5 dòng mỗi tên và tổng số ở cuối (`INFO SVA <tên>: <n> vi phạm`).

## 4. Assertion trong `tb_checker`

`tb_checker` nối với cổng của DUT trong `tb_top`, đánh giá ở sườn lên `pclk`, `disable iff (!presetn)` trừ hai assertion cần kiểm cả trong reset. Vi phạm được cộng vào `errors`.

| Tên | Thuộc tính | Phía | Ý nghĩa |
|---|---|---|---|
| `ap_pready_const` | `pready == 1` mọi chu kỳ, kể cả trong reset | completer (DUT) | spec 2, 5.1 |
| `ap_pslverr_only_access` | `pslverr → psel && penable` | completer | spec 5.2 |
| `ap_pslverr_zero_in_reset` | `!presetn → !pslverr` | completer | spec 2 |
| `ap_prdata_known` | `psel && penable → prdata` không có X | completer | spec 5.1 |
| `ap_reset_outputs` | sườn lên `presetn` → `tx = 1`, `rts_n = 1`, `irq = 0` | completer | spec 2 |
| `ap_rts_eq` | ở chu kỳ truy cập đọc STAT: `rts_n == STAT.rx_dis \|\| STAT.rx_done`; bỏ 2 chu kỳ sau lệnh ghi soft_rst | completer | spec 6.4, 6.5 |
| `ap_penable_after_psel` | `penable → psel && $past(psel)` | master (testbench) | pha truy cập luôn đứng sau pha setup |
| `ap_stable_in_access` | `psel && !penable ⇒ paddr, pwrite, pwdata, pstrb` giữ nguyên ở chu kỳ sau | master | tín hiệu ổn định suốt giao dịch |
| `ap_psel_hold` | `psel && !penable ⇒ psel` | master | psel không rơi giữa giao dịch |

Ba assertion phía master kiểm chính testbench: khi đội sửa `ApbMaster` hoặc viết tác nhân khác, vi phạm ở đây là lỗi của testbench, không phải của RTL.

## 5. Viết thêm test

1. Tạo `tb/tests/t_<mã>.sv` chứa một `task automatic t_<mã>();` với đầu tệp ghi mục spec, nội dung kiểm, tiêu chí đạt. Thân test dùng các tiện ích của `tests_pkg`: `tb_start()`, `wr()`, `rd()`, `rd_chk()`, `rd_stat()`, `uart_setup()`, `tx_char()`, `tx_and_check()`, `rx_and_check()`, `wait_stat()`, `wait_tx_done()`, `wait_rx_done()`, `get_frame()`, `check_frame()`, `soft_reset()`; các handle `apb`, `rm`, `utx`, `urx`, `sb`, `cov`, `vapb`, `vuart`.
2. Thêm `` `include "tests/t_<mã>.sv" `` vào `tests_pkg.sv` (trước `run_test`) và một dòng `"<mã>": t_<mã>();` vào `case` trong `run_test`.
3. Gọi `set_watchdog(<ns>)` ở đầu test theo tốc độ baud và số khung.
4. Mọi phép kiểm dùng `check(cond, msg)` hoặc `check_eq(got, exp, msg)` để được đếm vào `checks`/`errors`; thông tin tham khảo dùng `info(msg)`.
5. Thêm mã test vào `suites/<tên>.txt` để `make regress SUITE=<tên>` chạy.

Ví dụ đọc thanh ghi và kiểm:

```systemverilog
task automatic t_x1();
  logic [31:0] s;
  set_watchdog(1_000_000.0);
  tb_start();
  uart_setup(mk_cfg(8), BAUD_I115200);
  tx_and_check(8'h5A, mk_cfg(8), bit_ns(115200), "X1 khung 0x5A");
  rd_stat(s);
  check(s[ST_TX_DONE] === 1'b1, "tx_done = 1 sau khung");
endtask
```

## 6. Quy ước

- Testbench chỉ truy cập DUT qua cổng: không dùng tên phân cấp vào DUT (`dut.`, `tb_top.dut.`), không `bind` vào trong DUT; `grep -E "dut\.|tb_top\.dut" tb/` phải rỗng.
- `timescale 1ns/1ps`; `default_nettype none` trong module; mô hình UART bên ngoài dùng thời gian thực ns, không đồng bộ với `pclk`.
- Giao dịch APB: `ApbMaster` lái pha setup ở sườn lên `pclk`, pha truy cập ở sườn kế tiếp; `pslverr`, `pready`, `prdata` lấy mẫu ở sườn kết thúc pha truy cập; `idle_mode` 0/1/2 chọn số chu kỳ idle giữa hai giao dịch (0, 1, ngẫu nhiên 0–5).
- Bộ tham số kỹ thuật dùng trong test: `BAUD_REG[]` theo bảng spec 4.3; dung sai độ rộng bit ±1,0 % cộng sai số lượng tử hoá `T_pclk/(k·bit)`; `tx_done`, `rx_done` đo qua đọc STAT liên tục (phân giải 2 chu kỳ).
