# Báo cáo bộ test ẩn H (108 test)

## 1. Môi trường

| Mục | Giá trị |
|---|---|
| Ngày chạy | 2026-11-28 |
| Simulator | Questa Altera Starter FPGA Edition 2025.2 (25.1std), license `SW-QUESTA` |
| Tuỳ chọn | `-nocvg` (không có functional coverage), seed 1 |
| RTL | 9 tệp trong `APB_UART_Git/i2c-apb-uart/rtl/` |
| Bộ test | `pub_hid_tb/` trong repo `i2c-apb-uart` (copy `public-tests/` của thầy, bản 2026-11-20), `files_hidden.f` |
| CSV kết quả | `pub_hid_tb/reports/2026-11-28_hidden_seed1_q25_summary.csv` |

Thầy xác nhận gói test trên Siemens Questa Sim-64 2025.1_2; bản Altera 2025.2 không nằm trong phạm vi thầy đã kiểm. Cách chạy lại: `pub_hid_tb/CHAY_WINDOWS.md`.

## 2. Tổng hợp

| Nhóm | Nội dung | Mục spec | Trọng số phần A | PASS | FAIL |
|---|---|---|---|---|---|
| G1 | reset, đọc ghi thanh ghi, bit rfu, pstrb | 4, 5.1 | 6 | 12/12 | 0 |
| G2 | pslverr E1–E5, thanh ghi không đổi khi lỗi | 5.2 | 5 | 9/10 | 1 |
| G3 | TX: 24 khung × 7 tốc độ, ±1,0 %, cts_n, tx_dis | 4.3, 6.1, 6.3 | 9 | 30/30 | 0 |
| G4 | RX: 24 khung × 7 tốc độ × δ ±2,0 %, nhiễu, cờ lỗi, rx_dis | 6.2 | 10 | 31/36 | 5 |
| G5 | overrun, rts_n | 6.2, 6.4 | 4 | 7/8 | 1 |
| G6 | irq, IER, soft_rst giữa khung | 6.5, 7 | 3 | 8/8 | 0 |
| G7 | song công 1 000 ký tự | 1, 6 | 3 | 0/4 | 4 |
| **Tổng** | | | | **97/108** | **11** |

Bộ public (20 test P) cùng môi trường: 20/20 PASS.

## 3. Test FAIL

Nguyên nhân là đối chiếu dòng `ERR` với 3 lỗi RTL dưới đây. Chưa sửa RTL để chạy lại xác nhận.

1. **`rts_n` trễ `rx_done` 1 chu kỳ** (spec 6.4, assertion `ap_rts_eq`): `rtl/uart_regs.v:106` `rts_n_q <= cfg_q[6] | rx_done_q | srst_q | soft_rst_wr;` dùng `rx_done_q` của chu kỳ trước. Hướng sửa: tính `rts_n_q` từ giá trị kế tiếp của `rx_done_q` và `cfg_q[6]`.
2. **1 chu kỳ `rx_busy = 0` và `rx_done = 0` cuối khung nhận** (SI-08): `rtl/uart_rx.v:118` hạ `busy_q` cùng sườn phát xung `valid_q`, còn `rx_done_q` lên ở sườn sau. Hướng sửa: giữ `busy_q` thêm một chu kỳ.
3. **E3 khi ghi TXDATA với `pstrb[0] = 0`** (spec 5.2, SI-04): `rtl/uart_regs.v:45` `(sel_txdata & (|pstrb))`. Đặc tả 1.1 trong workspace ghi E3 khi `pstrb ≠ 0`; khung test theo đặc tả 1.2 chỉ báo E3 khi `pstrb[0] = 1`. Hướng sửa nếu theo 1.2: `(sel_txdata & pstrb[0])`.

| Test | checks | errors | Dòng ERR (mỗi dạng một dòng) | Nguyên nhân |
|---|---|---|---|---|
| H2.03 | 39086 | 2 | pslverr = 1, kỳ vọng 0 (ghi 0x000 strb=1110 data=0xffffff11) | `pslverr` khi ghi TXDATA với `pstrb[0] = 0`, `uart_regs.v:45` |
| H4.19 | 19285 | 3 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H4.28 | 50396 | 4 | SVA `ap_rts_eq` vi phạm<br>H4.28 8N1 115200: rx_busy = 1 ở lần đọc ngay trước | `rx_busy` hở 1 chu kỳ, `uart_rx.v:118`; kèm `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H4.29 | 180138 | 16 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H4.31 | 134 | 3 | lần 0: rts_n = 0 sau khi xoá rx_dis | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` (suy luận từ thông báo về `rts_n`) |
| H4.35 | 39619 | 12 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H5.07 | 623125 | 197 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H7.01 | 201773 | 16 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H7.02 | 219275 | 3 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H7.03 | 221003 | 2 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |
| H7.04 | 190478 | 8 | SVA `ap_rts_eq` vi phạm | `rts_n` trễ `rx_done` 1 chu kỳ, `uart_regs.v:106` |

## 4. Nội dung từng test

Mã nguồn test H bị mã hoá IEEE 1735, không đọc được. Cột "Nội dung kiểm" là các dòng `ERR` mà test in ra khi chạy trên module rỗng `tb/stub/apb_uart.v` (và trên RTL nhóm nếu test FAIL). Vì vậy:

- Đây là **mẫu** phép kiểm, không phải toàn bộ test: mỗi dạng thông báo lấy một dòng, tối đa 6 dòng.
- G1 và H2.01–H2.10 chạy hết test trên module rỗng. G3–G7 bị giới hạn 30 ms mô phỏng hoặc 60 s thực, nên chỉ thấy phần đầu của test.
- Giá trị "đọc" trong các dòng lấy từ module rỗng nên bằng 0; giá trị "kỳ vọng" là của test.
- Bỏ các dòng chung cho mọi test (`pready = 0`, assertion của khung).
- Một số chữ có dấu bị simulator làm hỏng byte, đã khôi phục theo ngữ cảnh.
- "checks", "errors", "Mô phỏng (ms)" lấy từ lần chạy trên RTL nhóm.

Hàm dùng chung của thầy cho test H nằm ở `tb/tests/h_lib.sv` (không mã hoá): `tx_sweep` (24 dạng khung, mẫu đầu `0x55`), `rx_sweep`/`rx_burst` (khung liền nhau, bên phát lệch δ), `tx_done_timing` (cửa sổ `[t_end − 2T, t_end + 6T]`), `rx_done_timing` (cửa sổ `[t_fall + (N − 9/16)·b + T, t_fall + (N − 1/2)·b + 8T]`), `duplex_batch` (song công, `cts_n` ngẫu nhiên, tiêm lỗi RX). Không biết chắc test nào gọi hàm nào.

### G1: reset, đọc ghi thanh ghi, bit rfu, pstrb (spec 4, 5.1)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H1.01 | PASS | 3330 | 0 | 2.27 | tx = 0 trong chu kỳ có reset<br>rts_n = 0 trong chu kỳ có reset<br>STAT sau reset: đọc 0x00000000, kỳ vọng 0x00000001<br>BAUD sau reset: đọc 0x00000000, kỳ vọng 0x0000900d<br>H1.01 TX sau reset: tx_done không lên 1 trong thời hạn<br>H1.01 TX sau reset: không thu được khung trên tx trong thời hạn |
| H1.02 | PASS | 144 | 0 | 0.01 | lần 0: STAT: đọc 0x00000000, kỳ vọng 0x00000001<br>lần 0: BAUD: đọc 0x00000000, kỳ vọng 0x0000900d |
| H1.03 | PASS | 768 | 0 | 0.02 | walk-1 0x000 bit 0: đọc 0x00000000, kỳ vọng 0x00000001<br>walk-1 BAUD bit 0: đọc 0x00000000, kỳ vọng 0x00000001 |
| H1.04 | PASS | 1200 | 0 | 0.03 | lượt 0: 0x000 strb=1011 data=0x4702d764: đọc 0x00000000, kỳ vọng 0x00000064 |
| H1.05 | PASS | 126 | 0 | 0.00 | div_frac = 0: đọc 0x00000000, kỳ vọng 0x0000000d<br>div_int = 0x001: đọc 0x00000000, kỳ vọng 0x00004001<br>rfu [31:16] đọc 0 (0xFFFF_900D): đọc 0x00000000, kỳ vọng 0x0000900d<br>rfu [31:16] đọc 0 (0x1234_C0A2): đọc 0x00000000, kỳ vọng 0x0000c0a2 |
| H1.06 | PASS | 3286 | 0 | 0.09 | H1.06: tx_done không lên 1 trong thời hạn |
| H1.07 | PASS | 302 | 0 | 0.01 | 0x000 lane 0 mẫu 0: đọc 0x00000000, kỳ vọng 0x00000014<br>BAUD lane 1 riêng: đọc 0x00000000, kỳ vọng 0x0000a50d |
| H1.08 | PASS | 600 | 0 | 0.02 | lượt 2: 0x014 strb=1001: đọc 0x00000000, kỳ vọng 0x000090b3 |
| H1.09 | PASS | 361 | 0 | 0.01 | lượt 0: đọc 0x000 ngay sau ghi: đọc 0x00000000, kỳ vọng 0x00000064<br>lượt 0: đọc B: đọc 0x00000000, kỳ vọng 0x00000038<br>lượt 0: đọc A: đọc 0x00000000, kỳ vọng 0x00000071 |
| H1.10 | PASS | 121 | 0 | 0.00 | đọc TXDATA với setup 1 chu kỳ: đọc 0x00000000, kỳ vọng 0x0000005a<br>đọc CFG với setup 1 chu kỳ: đọc 0x00000000, kỳ vọng 0x00000033<br>đọc STAT với setup 1 chu kỳ: đọc 0x00000000, kỳ vọng 0x00000011<br>đọc BAUD với setup 1 chu kỳ: đọc 0x00000000, kỳ vọng 0x00008145<br>đọc IER với setup 1 chu kỳ: đọc 0x00000000, kỳ vọng 0x00000006 |
| H1.11 | PASS | 75 | 0 | 0.28 | H1.11 (1): rx_done không lên 1 trong thời hạn<br>(1) đọc STAT lần 0: STAT=0x00 giữ cờ<br>(2) đọc STAT lần 0: STAT=0x00 giữ overrun<br>(2) RXDATA khung đầu: đọc 0x00000000, kỳ vọng 0x00000011<br>(3) STAT=0x00 sau ghi CFG = 0x60 (back-to-back) |
| H1.12 | PASS | 160 | 0 | 0.70 | H1.12 5N1 0xFF: rx_done không lên 1 trong thời hạn<br>H1.12 5N1 0xFF: rx_done = 0 khi đọc khung<br>H1.12 5N1 0xFF: RXDATA: đọc 0x00000000, kỳ vọng 0x0000001f |

### G2: pslverr E1–E5, thanh ghi không đổi khi lỗi (spec 5.2)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H2.01 | PASS | 348 | 0 | 0.01 | pslverr = 0, kỳ vọng 1 (đọc 0x414 strb=0000 data=0x00000000)<br>pslverr = 0, kỳ vọng 1 (ghi 0x414 strb=1011 data=0x4702d764)<br>sau 64 địa chỉ sai: TXDATA: đọc 0x00000000, kỳ vọng 0x000000a5<br>sau 64 địa chỉ sai: CFG: đọc 0x00000000, kỳ vọng 0x0000004b<br>sau 64 địa chỉ sai: BAUD: đọc 0x00000000, kỳ vọng 0x0000b028<br>sau 64 địa chỉ sai: IER: đọc 0x00000000, kỳ vọng 0x00000003 |
| H2.02 | PASS | 60 | 0 | 0.10 | pslverr = 0, kỳ vọng 1 (ghi 0x004 strb=0100 data=0xadd70414)<br>H2.02: rx_done không lên 1 trong thời hạn<br>STAT=0x00 giữ cờ sau ghi lỗi E2<br>RXDATA giữ nguyên sau ghi lỗi E2: đọc 0x00000000, kỳ vọng 0x00000096 |
| H2.03 | FAIL | 39086 | 2 | 2.08 | pslverr = 1, kỳ vọng 0 (ghi 0x000 strb=1110 data=0xffffff11)<br>pslverr = 0, kỳ vọng 1 (ghi 0x000 strb=0001 data=0xffffff11)<br>TXDATA giữ sau E3 lane 0: đọc 0x00000000, kỳ vọng 0x0000003c<br>TXDATA giữ sau ghi lane 3:1 khi bận: đọc 0x00000000, kỳ vọng 0x0000003c<br>TXDATA giữ sau ghi pstrb = 0000 khi bận: đọc 0x00000000, kỳ vọng 0x0000003c<br>TXDATA giữ sau ghi lane 1 khi bận: đọc 0x00000000, kỳ vọng 0x0000003c |
| H2.04 | PASS | 78146 | 0 | 3.13 | pslverr = 0, kỳ vọng 1 (ghi 0x00c strb=1111 data=0x00000001)<br>H2.04 (1): tx_done không lên 1 trong thời hạn<br>H2.04 (1): không thu được khung trên tx trong thời hạn<br>H2.04 khung 2: tx_done không lên 1 trong thời hạn<br>H2.04 khung 2: không thu được khung trên tx trong thời hạn |
| H2.05 | PASS | 39083 | 0 | 1.04 | pslverr = 0, kỳ vọng 1 (ghi 0x008 strb=0001 data=0x0000007f)<br>CFG giữ sau E4: đọc 0x00000000, kỳ vọng 0x00000003<br>CFG giữ sau ghi lane 3:1 khi bận: đọc 0x00000000, kỳ vọng 0x00000003<br>H2.05: tx_done không lên 1 trong thời hạn<br>H2.05: không thu được khung trên tx trong thời hạn<br>CFG ghi được khi tx_done = 1: đọc 0x00000000, kỳ vọng 0x0000001f |
| H2.06 | PASS | 34 | 0 | 1.15 | rx_busy = 1 giữa khung<br>pslverr = 0, kỳ vọng 1 (ghi 0x008 strb=0001 data=0x0000007f)<br>CFG giữ sau E4 (rx_busy): đọc 0x00000000, kỳ vọng 0x00000003<br>H2.06: rx_done không lên 1 trong thời hạn<br>H2.06 khung: rx_done = 0 khi đọc khung<br>H2.06 khung: RXDATA: đọc 0x00000000, kỳ vọng 0x00000096 |
| H2.07 | PASS | 39099 | 0 | 2.19 | pslverr = 0, kỳ vọng 1 (ghi 0x014 strb=0001 data=0x00008145)<br>(a) BAUD giữ khi đang phát: đọc 0x00000000, kỳ vọng 0x0000c0a2<br>(a) CFG giữ khi đang phát: đọc 0x00000000, kỳ vọng 0x00000003<br>H2.07 (a): tx_done không lên 1 trong thời hạn<br>H2.07 (a): không thu được khung trên tx trong thời hạn<br>(b) rx_busy = 1 giữa khung |
| H2.08 | PASS | 32 | 0 | 0.00 | pslverr = 0, kỳ vọng 1 (ghi 0x014 strb=0001 data=0x00000000)<br>BAUD giữ 0x0001 sau E5 lane 0: đọc 0x00000000, kỳ vọng 0x00000001<br>BAUD lane 1 = 0 với [7:0] = 0x0D không lỗi: đọc 0x00000000, kỳ vọng 0x0000000d<br>BAUD lane 1 = 0x50 không lỗi: đọc 0x00000000, kỳ vọng 0x0000500d |
| H2.09 | PASS | 39158 | 0 | 2.09 | pslverr = 0, kỳ vọng 1 (ghi 0x01c strb=1111 data=0xffffffff)<br>sau E1: TXDATA: đọc 0x00000000, kỳ vọng 0x00000077<br>sau E1: CFG: đọc 0x00000000, kỳ vọng 0x00000003<br>sau E1: BAUD: đọc 0x00000000, kỳ vọng 0x0000c0a2<br>sau E1: IER: đọc 0x00000000, kỳ vọng 0x00000005<br>sau E3 TXDATA: TXDATA: đọc 0x00000000, kỳ vọng 0x00000077 |
| H2.10 | PASS | 56 | 0 | 2.40 | (a) STAT sau soft_rst: đọc 0x00000000, kỳ vọng 0x00000001<br>(b) STAT sau soft_rst khi đang phát: đọc 0x00000000, kỳ vọng 0x00000001<br>(b) BAUD sau soft_rst: đọc 0x00000000, kỳ vọng 0x0000900d<br>(c) STAT sau soft_rst khi đang nhận: đọc 0x00000000, kỳ vọng 0x00000001<br>(d) BAUD sau soft_rst pstrb = 0010: đọc 0x00000000, kỳ vọng 0x0000900d<br>(e) STAT sau soft_rst 0xFFFF_FFFF: đọc 0x00000000, kỳ vọng 0x00000001 |

### G3: TX: 24 khung × 7 tốc độ, ±1,0 %, cts_n, tx_dis (spec 4.3, 6.1, 6.3)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H3.01 | PASS | 17737 | 0 | 295.67 | H3.01 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.01 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.02 | PASS | 17737 | 0 | 148.18 | H3.02 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.02 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.03 | PASS | 17737 | 0 | 74.32 | H3.03 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.03 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.04 | PASS | 17620 | 0 | 37.14 | H3.04 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.04 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.05 | PASS | 17296 | 0 | 18.55 | H3.05 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.05 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.06 | PASS | 17035 | 0 | 12.39 | H3.06 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.06 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.07 | PASS | 16252 | 0 | 6.21 | H3.07 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.07 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.08 | PASS | 50073 | 0 | 1.33 | H3.08 5N1 0x5f: tx_done không lên 1 trong thời hạn<br>H3.08 5N1 0x5f: không thu được khung trên tx trong thời hạn |
| H3.09 | PASS | 74576 | 0 | 1.99 | H3.09 5O1 0x14: tx_done không lên 1 trong thời hạn<br>H3.09 5O1 0x14: không thu được khung trên tx trong thời hạn<br>watchdog: test không kết thúc sau 10000000 ns |
| H3.10 | PASS | 18958 | 0 | 0.51 | H3.10 8N1 115200: tx_done không lên 1 trong thời hạn<br>H3.10 8N1 115200: không thu được khung trên tx trong thời hạn |
| H3.11 | PASS | 20911 | 0 | 0.56 | H3.11 8N2 115200: tx_done không lên 1 trong thời hạn<br>H3.11 8N2 115200: không thu được khung trên tx trong thời hạn |
| H3.12 | PASS | 9818 | 0 | 0.30 | H3.12 trễ 0: tx_done không lên 1 trong thời hạn<br>H3.12 trễ 0: không thu được khung trên tx trong thời hạn<br>tx = 1, không khung khi chờ cts_n |
| H3.13 | PASS | 3332 | 0 | 0.13 | tx = 1 khi chờ cts_n<br>pslverr = 0, kỳ vọng 1 (ghi 0x000 strb=0001 data=0x00000011)<br>khi chờ cts_n: TXDATA: đọc 0x00000000, kỳ vọng 0x0000003c<br>khi chờ cts_n: CFG: đọc 0x00000000, kỳ vọng 0x00000003<br>khi chờ cts_n: BAUD: đọc 0x00000000, kỳ vọng 0x0000900d<br>H3.13: tx_done không lên 1 trong thời hạn |
| H3.14 | PASS | 5737 | 0 | 0.29 | watchdog: test không kết thúc sau 10000000 ns |
| H3.15 | PASS | 3307 | 0 | 0.26 | irq = 1 trước start_tx<br>lần 0: tx_done = 1 sau start_tx khi tx_dis = 1<br>lần 0: irq giữ 1<br>không khung khi tx_dis = 1<br>H3.15 khung sau khi tx_dis = 0: tx_done không lên 1 trong thời hạn<br>H3.15 khung sau khi tx_dis = 0: không thu được khung trên tx trong thời hạn |
| H3.16 | PASS | 60570 | 0 | 2.08 | watchdog: test không kết thúc sau 30000000 ns |
| H3.17 | PASS | 65383 | 0 | 1.74 | H3.17 khung 0: tx_done không lên 1 trong thời hạn |
| H3.18 | PASS | 1974 | 0 | 9.92 | H3.18 115200 baud khung 0: tx_done không lên 1 trong thời hạn<br>H3.18 115200 baud khung 0: không thu được khung trên tx trong thời hạn |
| H3.19 | PASS | 19747 | 0 | 3.02 | Không thấy thông báo riêng trong phần đã chạy |
| H3.20 | PASS | 15370 | 0 | 3.13 | H3.20 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.20 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.21 | PASS | 13561 | 0 | 1.55 | H3.21 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.21 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.22 | PASS | 10483 | 0 | 0.79 | H3.22 5N1 #0 0x55: tx_done không lên 1 trong thời hạn<br>H3.22 5N1 #0 0x55: không thu được khung trên tx trong thời hạn |
| H3.23 | PASS | 3182731 | 0 | 84.85 | H3.23 khung 0 7O2 38400 baud 0x85: tx_done không lên 1 trong thời hạn<br>H3.23 khung 0 7O2 38400 baud 0x85: không thu được khung trên tx trong thời hạn |
| H3.24 | PASS | 3207433 | 0 | 85.51 | H3.24 khung 0 5N2 38400 baud 0x05: tx_done không lên 1 trong thời hạn<br>H3.24 khung 0 5N2 38400 baud 0x05: không thu được khung trên tx trong thời hạn |
| H3.25 | PASS | 3122461 | 0 | 83.24 | H3.25 khung 0 8E2 115200 baud 0x47: tx_done không lên 1 trong thời hạn<br>H3.25 khung 0 8E2 115200 baud 0x47: không thu được khung trên tx trong thời hạn |
| H3.26 | PASS | 3274 | 0 | 0.89 | tx ≠ 1 ở 10000 chu kỳ sau reset<br>H3.26 khung: tx_done không lên 1 trong thời hạn<br>H3.26 khung: không thu được khung trên tx trong thời hạn<br>tx ≠ 1 ở 10000 chu kỳ sau khung |
| H3.27 | PASS | 33 | 0 | 2.80 | (a) không khung khi start_tx cùng lệnh soft_rst<br>(a) STAT: đọc 0x00000000, kỳ vọng 0x00000001<br>(a) BAUD: đọc 0x00000000, kỳ vọng 0x0000900d<br>watchdog: test không kết thúc sau 30000000 ns |
| H3.28 | PASS | 3293 | 0 | 0.26 | lệnh 0: tx_done = 1<br>không khung sau các lệnh start_tx = 0<br>H3.28 khung: tx_done không lên 1 trong thời hạn<br>H3.28 khung: không thu được khung trên tx trong thời hạn |
| H3.29 | PASS | 32684 | 0 | 0.87 | H3.29 khung 0: tx_done không lên 1 trong thời hạn<br>H3.29 khung 0: không thu được khung trên tx trong thời hạn |
| H3.30 | PASS | 6541 | 0 | 0.35 | H3.30 khung d1: tx_done không lên 1 trong thời hạn<br>H3.30 khung d1: không thu được khung trên tx trong thời hạn<br>H3.30 d2: tx_done không lên 1 trong thời hạn<br>H3.30 d2: không thu được khung trên tx trong thời hạn |

### G4: RX: 24 khung × 7 tốc độ × δ ±2,0 %, nhiễu, cờ lỗi, rx_dis (spec 6.2)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H4.01 | PASS | 22111 | 0 | 217.69 | H4.01 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.01 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.01 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.02 | PASS | 22300 | 0 | 213.34 | H4.02 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.02 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.02 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.03 | PASS | 22519 | 0 | 209.15 | H4.03 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.03 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.03 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.04 | PASS | 22006 | 0 | 108.85 | H4.04 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.04 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.04 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.05 | PASS | 22240 | 0 | 106.67 | H4.05 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.05 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.05 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.06 | PASS | 22441 | 0 | 104.58 | H4.06 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.06 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.06 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.07 | PASS | 21817 | 0 | 54.43 | H4.07 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.07 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.07 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.08 | PASS | 22111 | 0 | 53.34 | H4.08 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.08 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.08 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.09 | PASS | 22291 | 0 | 52.29 | H4.09 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.09 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.09 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.10 | PASS | 21451 | 0 | 27.22 | H4.10 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.10 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.10 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.11 | PASS | 21745 | 0 | 26.67 | H4.11 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.11 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.11 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.12 | PASS | 22024 | 0 | 26.15 | H4.12 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.12 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.12 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.13 | PASS | 20977 | 0 | 13.61 | H4.13 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.13 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.13 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.14 | PASS | 21232 | 0 | 13.34 | H4.14 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.14 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.14 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.15 | PASS | 21511 | 0 | 13.08 | H4.15 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.15 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.15 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.16 | PASS | 20536 | 0 | 9.07 | H4.16 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.16 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.16 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.17 | PASS | 20347 | 0 | 8.89 | H4.17 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.17 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.17 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.18 | PASS | 20794 | 0 | 8.72 | H4.18 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.18 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.18 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.19 | FAIL | 19285 | 3 | 4.54 | H4.19 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.19 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.19 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.20 | PASS | 19105 | 0 | 4.45 | H4.20 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.20 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.20 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.21 | PASS | 18904 | 0 | 4.36 | H4.21 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.21 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.21 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.22 | PASS | 252 | 0 | 29.75 | 2400 baud: STAT 2 bit sau xung 0.30 bit: đọc 0x00000000, kỳ vọng 0x00000001<br>H4.22 2400 baud khung sau xung: rx_done không lên 1 trong thời hạn<br>H4.22 2400 baud khung sau xung: rx_done = 0 khi đọc khung<br>H4.22 2400 baud khung sau xung: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.23 | PASS | 180 | 0 | 18.72 | 115200 baud 8N1: STAT sau start bit giả: đọc 0x00000000, kỳ vọng 0x00000001<br>H4.23: rx_done không lên 1 trong thời hạn<br>H4.23 115200 baud 8N1: rx_done = 0 khi đọc khung<br>H4.23 115200 baud 8N1: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.24 | PASS | 360 | 0 | 2.72 | H4.24 5O1 sai parity: rx_done không lên 1 trong thời hạn<br>H4.24 5O1 sai parity: rx_done = 0 khi đọc khung<br>H4.24 5O1 sai parity: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>H4.24 5O1 sai parity: parity_err = 0, kỳ vọng 1<br>H4.24 5O1 đúng parity: rx_done không lên 1 trong thời hạn<br>H4.24 5O1 đúng parity: rx_done = 0 khi đọc khung |
| H4.25 | PASS | 216 | 0 | 10.44 | H4.25 5N1 stop = 0: rx_done không lên 1 trong thời hạn<br>H4.25 5N1 stop = 0: rx_done = 0 khi đọc khung<br>H4.25 5N1 stop = 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>H4.25 5N1 stop = 0: frame_err = 0, kỳ vọng 1<br>H4.25 5N1 khung đúng: rx_done không lên 1 trong thời hạn<br>H4.25 5N1 khung đúng: rx_done = 0 khi đọc khung |
| H4.26 | PASS | 272 | 0 | 1.60 | H4.26 5N2 stop 2 = 0: rx_done không lên 1 trong thời hạn<br>H4.26 5N2 stop 2 = 0: rx_done = 0 khi đọc khung<br>H4.26 5N2 stop 2 = 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>H4.26 5N2 stop 2 = 0: frame_err = 0, kỳ vọng 1<br>H4.26 5N2 cả hai stop = 0: rx_done không lên 1 trong thời hạn<br>H4.26 5N2 cả hai stop = 0: rx_done = 0 khi đọc khung |
| H4.27 | PASS | 108 | 0 | 0.59 | H4.27 8E1 parity + frame: rx_done không lên 1 trong thời hạn<br>H4.27 8E1 parity + frame: rx_done = 0 khi đọc khung<br>H4.27 8E1 parity + frame: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>H4.27 8E1 parity + frame: parity_err = 0, kỳ vọng 1<br>H4.27 8E1 parity + frame: frame_err = 0, kỳ vọng 1<br>H4.27 8E1 khung đúng: rx_done không lên 1 trong thời hạn |
| H4.28 | FAIL | 50396 | 4 | 1.81 | H4.28 8N1 115200: rx_busy = 1 ở lần đọc ngay trước<br>H4.28 8N1 115200: rx_done không lên 1<br>H4.28 8N1 115200: RXDATA: đọc 0x00000000, kỳ vọng 0x0000005a<br>rx_busy = 0 tại 0,75 bit sau sườn xuống start bit<br>H4.28 khung cuối: rx_done không lên 1 trong thời hạn<br>H4.28 RXDATA khung cuối: đọc 0x00000000, kỳ vọng 0x000000c3 |
| H4.29 | FAIL | 180138 | 16 | 54.47 | H4.29 115200 +4 % khung 0: rx_done không lên 1 trong thời hạn<br>H4.29 115200 +4 % khung 0: rx_done = 0 khi đọc khung<br>H4.29 115200 +4 % khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.30 | PASS | 87 | 0 | 0.48 | tình huống 0: rx_done = 1 trước khi đọc<br>tình huống 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>tình huống 0: STAT = 0x00 ở lệnh đọc liền sau RXDATA<br>tình huống 0: STAT = 0x00 sau 1 idle<br>tình huống 1: parity_err = 1 trước khi đọc<br>tình huống 2: frame_err = 1 trước khi đọc |
| H4.31 | FAIL | 134 | 3 | 8.34 | lần 0: rts_n = 0 sau khi xoá rx_dis<br>H4.31 khung trước khi rx_dis = 1: rx_done không lên 1 trong thời hạn<br>H4.31 khung trước khi rx_dis = 1: rx_done = 0 khi đọc khung<br>H4.31 khung trước khi rx_dis = 1: RXDATA: đọc 0x00000000, kỳ vọng 0x000000a5<br>lần 0: STAT trước khung khi rx_dis = 1: đọc 0x00000000, kỳ vọng 0x00000021<br>lần 0: rts_n = 1 giữa khung khi rx_dis = 1 |
| H4.32 | PASS | 57 | 0 | 0.50 | STAT sau 2 khung khi rx_dis = 1: đọc 0x00000000, kỳ vọng 0x00000021<br>rts_n = 1 khi rx_dis = 1<br>H4.32 khung sau khi rx_dis = 0: rx_done không lên 1 trong thời hạn<br>H4.32 khung sau khi rx_dis = 0: rx_done = 0 khi đọc khung<br>H4.32 khung sau khi rx_dis = 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000033<br>STAT sau khung khi rx_dis = 1 lần 2: đọc 0x00000000, kỳ vọng 0x00000021 |
| H4.33 | PASS | 312 | 0 | 1.49 | H4.33 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.33 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.33 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H4.34 | PASS | 68 | 0 | 2.60 | 9600 baud: STAT ngay sau soft_rst giữa khung: đọc 0x00000000, kỳ vọng 0x00000001<br>9600 baud: STAT sau khi rx nghỉ: đọc 0x00000000, kỳ vọng 0x00000001<br>H4.34 9600 baud khung sau soft_rst: rx_done không lên 1 trong thời hạn<br>H4.34 9600 baud khung sau soft_rst: rx_done = 0 khi đọc khung<br>H4.34 9600 baud khung sau soft_rst: RXDATA: đọc 0x00000000, kỳ vọng 0x00000064 |
| H4.35 | FAIL | 39619 | 12 | 4.28 | H4.35 230400 −2 % 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.35 230400 −2 % 5N1 khung 0: rx_done = 0 khi đọc khung<br>H4.35 230400 −2 % 5N1 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014<br>H4.35 230400 +2 % 5N1 khung 0: rx_done không lên 1 trong thời hạn<br>H4.35 230400 +2 % 5N1 khung 0: rx_done = 0 khi đọc khung |
| H4.36 | PASS | 3551 | 0 | 897.44 | Không thấy thông báo riêng trong phần đã chạy |

### G5: overrun, rts_n (spec 6.2, 6.4)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H5.01 | PASS | 99 | 0 | 2.86 | 8N1: STAT=0x00 có rx_done, overrun<br>8N1: RXDATA giữ khung đầu: đọc 0x00000000, kỳ vọng 0x00000014<br>8N1: STAT=0x00 sau đọc RXDATA<br>H5.01 8N1 khung thứ ba: rx_done không lên 1 trong thời hạn<br>H5.01 8N1 khung thứ ba: rx_done = 0 khi đọc khung<br>H5.01 8N1 khung thứ ba: RXDATA: đọc 0x00000000, kỳ vọng 0x0000001b |
| H5.02 | PASS | 44 | 0 | 0.63 | lần 0: STAT=0x00 có rx_done, overrun<br>lần 0: RXDATA giữ khung đầu: đọc 0x00000000, kỳ vọng 0x00000014<br>lần 0: STAT=0x00 sau đọc<br>H5.02 khung sau: rx_done không lên 1 trong thời hạn<br>H5.02 khung sau: rx_done = 0 khi đọc khung<br>H5.02 khung sau: RXDATA: đọc 0x00000000, kỳ vọng 0x00000018 |
| H5.03 | PASS | 85 | 0 | 0.91 | lượt 0: overrun = 1<br>H5.03 lượt 0 khung thứ ba: rx_done không lên 1 trong thời hạn<br>H5.03 lượt 0 khung thứ ba: rx_done = 0 khi đọc khung<br>H5.03 lượt 0 khung thứ ba: RXDATA: đọc 0x00000000, kỳ vọng 0x0000001b |
| H5.04 | PASS | 105 | 0 | 0.87 | H5.04 khung 0: rx_done không lên 1 trong thời hạn<br>khung 0: rts_n = 1 khi rx_done = 1<br>rts_n có 0 sườn lên, kỳ vọng 10 |
| H5.05 | PASS | 26 | 0 | 0.09 | (a) rts_n = 1 khi rx_dis = 1<br>H5.05: rx_done không lên 1 trong thời hạn<br>(b) rts_n = 1 khi rx_done = 1<br>(b) rts_n = 1 khi rx_dis = 1 và rx_done = 1<br>(b) RXDATA: đọc 0x00000000, kỳ vọng 0x0000005a |
| H5.06 | PASS | 30 | 0 | 0.00 | trong reset chu kỳ 0: rts_n = 0<br>lần 0: rts_n = 1 trong reset mềm (mẫu 0, 0)<br>lần 0: STAT sau reset mềm: đọc 0x00000000, kỳ vọng 0x00000001 |
| H5.07 | FAIL | 623125 | 197 | 33.71 | H5.07 khung 0: rx_done không lên 1 trong thời hạn<br>H5.07 khung 0: rx_done = 0 khi đọc khung<br>H5.07 khung 0: RXDATA: đọc 0x00000000, kỳ vọng 0x00000014 |
| H5.08 | PASS | 46 | 0 | 0.60 | trường hợp 0: STAT=0x00 có rx_done, overrun<br>trường hợp 0: RXDATA giữ khung đầu: đọc 0x00000000, kỳ vọng 0x00000014<br>trường hợp 0: STAT=0x00 sau đọc<br>trường hợp 1: parity_err = 0 |

### G6: irq, IER, soft_rst giữa khung (spec 6.5, 7)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H6.01 | PASS | 42355 | 0 | 2.26 | irq = 1 khi rảnh<br>H6.01: tx_done không lên 1 trong thời hạn<br>115200 baud khung 0: irq = 1 sau tx_done<br>H6.01: không thu được khung trên tx trong thời hạn |
| H6.02 | PASS | 34 | 0 | 0.26 | H6.02: rx_done không lên 1 trong thời hạn<br>khung 0: irq = 1 khi rx_done = 1 |
| H6.03 | PASS | 42 | 0 | 0.40 | H6.03: rx_done không lên 1 trong thời hạn<br>lần 0: cờ parity_err = 1<br>lần 0: irq = 1 do parity_err<br>H6.03 khung đúng: rx_done không lên 1 trong thời hạn |
| H6.04 | PASS | 42 | 0 | 0.37 | H6.04: rx_done không lên 1 trong thời hạn<br>lần 0: cờ frame_err = 1<br>lần 0: irq = 1 do frame_err<br>H6.04 khung đúng: rx_done không lên 1 trong thời hạn |
| H6.05 | PASS | 42 | 0 | 0.54 | H6.05: rx_done không lên 1 trong thời hạn<br>lần 0: cờ overrun = 1<br>lần 0: irq = 1 do overrun<br>H6.05 khung đúng: rx_done không lên 1 trong thời hạn |
| H6.06 | PASS | 42 | 0 | 0.10 | H6.06: rx_done không lên 1 trong thời hạn<br>cờ rx_done, parity_err, tx_done đều 1<br>IER = 0x2: irq = 0<br>IER = 0x1 (tx_done = 1): irq = 1 |
| H6.07 | PASS | 3330 | 0 | 0.18 | irq = 1 trước soft_rst<br>STAT sau soft_rst: đọc 0x00000000, kỳ vọng 0x00000001<br>BAUD sau soft_rst: đọc 0x00000000, kỳ vọng 0x0000900d<br>tx = 1 sau soft_rst<br>H6.07 TX sau soft_rst: tx_done không lên 1 trong thời hạn<br>H6.07 TX sau soft_rst: không thu được khung trên tx trong thời hạn |
| H6.08 | PASS | 3308 | 0 | 2.48 | tx = 1 trong 2 chu kỳ sau soft_rst<br>STAT ngay sau soft_rst khi TX, RX bận: đọc 0x00000000, kỳ vọng 0x00000001<br>STAT sau khi hai đường nghỉ: đọc 0x00000000, kỳ vọng 0x00000001<br>H6.08 TX sau soft_rst: tx_done không lên 1 trong thời hạn<br>H6.08 TX sau soft_rst: không thu được khung trên tx trong thời hạn<br>H6.08 RX sau soft_rst: rx_done không lên 1 trong thời hạn |

### G7: song công 1 000 ký tự (spec 1, 6)

| Test | Kết quả | checks | errors | Mô phỏng (ms) | Nội dung kiểm |
|---|---|---|---|---|---|
| H7.01 | FAIL | 201773 | 16 | 142.87 | H7.01 đợt 0 8E1 RX 0: rx_done không lên 1 trong thời hạn<br>H7.01 đợt 0 8E1 RX 0: rx_done = 0 khi đọc khung<br>H7.01 đợt 0 8E1 RX 0: RXDATA: đọc 0x00000000, kỳ vọng 0x000000c8<br>H7.01 đợt 0 8E1 TX 0: tx_done không lên 1 trong thời hạn<br>H7.01 đợt 0 8E1 TX 0: không thu được khung trên tx trong thời hạn |
| H7.02 | FAIL | 219275 | 3 | 345.43 | H7.02 57600 đợt 0 7E2 RX 0: rx_done không lên 1 trong thời hạn<br>H7.02 57600 đợt 0 7E2 RX 0: rx_done = 0 khi đọc khung<br>H7.02 57600 đợt 0 7E2 RX 0: RXDATA: đọc 0x00000000, kỳ vọng 0x0000001d<br>H7.02 57600 đợt 0 7E2 TX 0: tx_done không lên 1 trong thời hạn<br>H7.02 57600 đợt 0 7E2 TX 0: không thu được khung trên tx trong thời hạn |
| H7.03 | FAIL | 221003 | 2 | 951.03 | H7.03 38400 đợt 0 8N2 RX 0: rx_done không lên 1 trong thời hạn<br>H7.03 38400 đợt 0 8N2 RX 0: rx_done = 0 khi đọc khung<br>H7.03 38400 đợt 0 8N2 RX 0: RXDATA: đọc 0x00000000, kỳ vọng 0x0000006a<br>H7.03 38400 đợt 0 8N2 TX 0: tx_done không lên 1 trong thời hạn<br>H7.03 38400 đợt 0 8N2 TX 0: không thu được khung trên tx trong thời hạn |
| H7.04 | FAIL | 190478 | 8 | 134.28 | H7.04 đợt 0 7E2 RX 0: rx_done không lên 1 trong thời hạn<br>H7.04 đợt 0 7E2 RX 0: rx_done = 0 khi đọc khung<br>H7.04 đợt 0 7E2 RX 0: RXDATA: đọc 0x00000000, kỳ vọng 0x0000001d<br>H7.04 đợt 0 7E2 TX 0: tx_done không lên 1 trong thời hạn<br>H7.04 đợt 0 7E2 TX 0: không thu được khung trên tx trong thời hạn |
