# Testplan APB-UART

Tài liệu này lập testplan cho DUT `apb_uart` theo hướng dẫn "Testplan và testbench APB-UART" (ET4030, đặc tả 1.2, tiêu chí chấm phần A, D, E4–E5).

- Cột **Mục** dùng số mục của đặc tả 1.2 như trong hướng dẫn: 2 cổng, 4 thanh ghi, 5.1 APB/pstrb, 5.2 pslverr, 6.1 TX, 6.2 RX, 6.3 thời điểm TX/cts_n, 6.4 rts_n, 6.5 soft_rst, 7 irq.
- Cột **REQ** trỏ tới mã yêu cầu trong đặc tả của nhóm (`docs/specs/APB_UART_Specification_vi.md`).

---

## 0. Quy ước

### 0.1 DUT và môi trường

| Mục | Giá trị |
|---|---|
| DUT | `apb_uart`, 16 cổng, nối theo tên |
| Clock | `pclk` 25 MHz (40 ns) |
| Reset | `presetn` mức thấp, không đồng bộ; `tb_start()` giữ 3 chu kỳ |
| Ngôn ngữ testbench | SystemVerilog IEEE 1800-2017, không UVM |
| Mô phỏng | Questa Sim-64 2025.1_2 |
| Chọn test | `+TEST=<mã>`, `+SEED=<n>` |

### 0.2 Quy tắc quan sát (bắt buộc cho phần D2)

Testbench **chỉ** nhìn 16 cổng của DUT. Trạng thái bên trong chỉ được biết qua:

- thanh ghi đọc bằng APB: `TXDATA`, `RXDATA`, `CFG`, `CTRL`, `STAT`, `BAUD`, `IER`;
- chân `tx`, `rts_n`, `irq`, `pready`, `pslverr`, `prdata`.

Không dùng tên phân cấp (`dut.u_tx.state`…). Testbench dùng tên phân cấp sẽ không chạy được với mutant của ban tổ chức, và phần D2 bằng 0.

### 0.3 Kết quả mỗi test

- Mọi so sánh đi qua `check()` hoặc `check_eq()` để được đếm.
- Cuối mô phỏng `report()` in **đúng một dòng**:
  - `PASS <mã> checks=<n> errors=0`
  - `FAIL <mã> checks=<n> errors=<m>`, và mô phỏng thoát mã khác 0.
- Mỗi lần `check()` sai in một dòng `ERR <thời điểm> <tag>`. Tag ghi mã test, dạng khung và nội dung kiểm, ví dụ `P4.3 8E1 sai parity`.
- Mỗi test đặt `set_watchdog()`. Hết giờ thì in dòng `watchdog` và FAIL.

### 0.4 Hằng số dùng trong testplan

| Ký hiệu | Ý nghĩa | Giá trị |
|---|---|---|
| T_bit | Độ dài 1 bit | 16·div_int + div_frac chu kỳ pclk |
| Reset STAT | | `0x0000_0001` |
| Reset BAUD | 115 200 baud | `0x0000_900D` (217 chu kỳ/bit, 8,68 µs) |
| Khung dài nhất | 8 bit, parity, 2 stop | 12 bit: 5,0 ms ở 2 400 baud; 104,2 µs ở 115 200 baud |
| Sai lệch TX cho phép | độ rộng bit đo trên `tx` | ±1,0 % so với danh định |
| Sai lệch RX phải chịu được | bên phát lệch δ | ±2,0 % (bắt buộc), ±3,0 % (cộng điểm) |

Bảng BAUD dùng trong `tb_pkg` (25 MHz):

| Chỉ số | Baud | BAUD | Chu kỳ/bit | Mức |
|---|---|---|---|---|
| 0 | 2 400 | `0x128B` | 10 417 | bắt buộc |
| 1 | 4 800 | `0x8145` | 5 208 | bắt buộc |
| 2 | 9 600 | `0xC0A2` | 2 604 | bắt buộc |
| 3 | 19 200 | `0x6051` | 1 302 | bắt buộc |
| 4 | 38 400 | `0xB028` | 651 | bắt buộc |
| 5 | 57 600 | `0x201B` | 434 | bắt buộc |
| 6 | 115 200 | `0x900D` | 217 | bắt buộc (reset) |
| 7 | 230 400 | `0xD006` | 109 | cộng điểm |
| 8 | 460 800 | `0x6003` | 54 | cộng điểm |
| 9 | 921 600 | `0xB001` | 27 | cộng điểm |

---

## 1. Không gian cấu hình

| Chiều | Giá trị | Số lượng |
|---|---|---|
| Độ dài dữ liệu N | 5, 6, 7, 8 | 4 |
| Parity | không, chẵn, lẻ | 3 |
| Stop bit | 1, 2 | 2 |
| **Dạng khung** | 4 × 3 × 2 | **24** |
| Tốc độ bắt buộc | 2 400 … 115 200 | 7 |
| Tốc độ cộng điểm | 230 400, 460 800, 921 600 | 3 |
| Độ lệch bên phát δ (RX) | −2,0 %, 0, +2,0 % (thêm ±3,0 % cho phần cộng điểm) | 3 (5) |

- **TX:** 24 khung × 7 tốc độ = 168 tổ hợp.
- **RX:** 24 khung × 7 tốc độ × 3 δ = 504 tổ hợp, mỗi tổ hợp vài khung.

Quét đủ là khả thi nếu chia thành nhiều test theo tốc độ và δ: tốc độ thấp chạy ít khung mỗi dạng, tốc độ 115 200 chạy nhiều khung và dữ liệu ngẫu nhiên.

Ký hiệu dạng khung: `<N><P><S>`, với P ∈ {N, E, O}. Ví dụ `8E2` = 8 bit, parity chẵn, 2 stop.

---

## 2. Bảng yêu cầu (bước 1)

Mỗi dòng là một yêu cầu kiểm được. Cột **Test** trỏ tới test ở mục 3. Yêu cầu chưa ghi được kỳ vọng hoặc thời điểm cụ thể được liệt kê ở mục 7 (câu hỏi cho giảng viên).

### 2.1 Cổng và reset (mục 2)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R01 | 2 | IO-01 | Tên module, tên/độ rộng/hướng 16 cổng đúng bảng | biên dịch với `tb_top` | log biên dịch | biên dịch không lỗi | lúc biên dịch | mọi test |
| R02 | 2 | IO-02 | Output trong reset | `presetn = 0` | `tx`, `rts_n`, `irq`, `pslverr`, `pready` | 1, 1, 0, 0, 1 | trong reset | P1.1 |
| R03 | 2 | IO-02 | Output ngay sau reset | nhả `presetn` | như trên | `tx = 1`, `irq = 0`, `pslverr = 0`, `pready = 1` | chu kỳ đầu sau reset | P1.1 |
| R04 | 2 | IO-03 | Reset không đồng bộ | kéo `presetn = 0` giữa khung TX, lệch sườn `pclk` | `tx`, `rts_n`, `irq` | về giá trị reset ngay, không chờ sườn `pclk` | ngay sau sườn xuống `presetn` | D1.08 |
| R05 | 2, 6.4 | FC-01 | `rts_n` sau reset | nhả reset, CFG = 0 | `rts_n` | 0 (rx_dis = 0, rx_done = 0) | vài chu kỳ sau reset | P1.1 |

### 2.2 Thanh ghi (mục 4)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R06 | 4 | REG-02 | Giá trị reset 7 thanh ghi | reset | đọc 0x00 … 0x18 | 0, 0, 0, 0, `0x1`, `0x900D`, 0; `pslverr = 0` | sau reset | P1.2 |
| R07 | 4 | REG-03 | RW đúng các trường | ghi mẫu `0x55`/`0xAA`/ngẫu nhiên khi rảnh | đọc lại | TXDATA[7:0], CFG[6:0], BAUD[15:0], IER[2:0] đúng giá trị ghi | sau mỗi lần ghi | D1.02 |
| R08 | 4 | REG-04 | Bit rfu đọc 0, ghi không tác dụng | ghi `0xFFFF_FFFF` (BAUD: giữ div_int ≠ 0) | đọc lại | chỉ trường hợp lệ đổi; rfu = 0 | sau mỗi lần ghi | D1.01 |
| R09 | 4.1 | FRM-02 | TXDATA giữ đủ 8 bit khi N < 8 | CFG 5N1, ghi TXDATA = `0xFF` | đọc TXDATA | `0xFF` | sau ghi | D1.07 |
| R10 | 4.2 | RX-02 | RXDATA[7:N] = 0 | nhận khung N = 5, 6, 7 | đọc RXDATA | bit trên N bằng 0 | sau rx_done | D4.05 |
| R11 | 4.3 | — | CFG reset = 5N1 | reset, phát 1 khung | `tx` | khung 7 bit, 5 bit dữ liệu | sau start_tx | D3.06 |
| R12 | 4.4 | TX-03 | CTRL đọc trả 0 | ghi `start_tx = 1` rồi đọc ngay; ghi `soft_rst` rồi đọc | đọc CTRL | 0 | chu kỳ ngay sau ghi | D1.04 |
| R13 | 4.5 | REG-05 | STAT[4] = CFG[5], STAT[5] = CFG[6] | ghi 4 tổ hợp tx_dis/rx_dis | đọc STAT | bản sao đúng | sau mỗi ghi | D1.03 |
| R14 | 4.5 | TX-04 | `tx_done` = 1 khi rảnh, 0 khi phát | start_tx | đọc STAT liên tục | 1 → 0 → 1 | trong và sau khung | P3.2 |
| R15 | 4.5 | RX-07 | `rx_busy` = 1 trong lúc nhận | phát khung vào `rx` | đọc STAT giữa khung | `rx_busy = 1`; về 0 khi `rx_done` lên | giữa khung, cuối khung | D4.10 |
| R16 | 4.5, 6.2 | RX-08 | Đọc RXDATA xoá 4 cờ | khung lỗi parity + stop, rồi overrun | đọc RXDATA, đọc STAT | rx_done, parity_err, frame_err, overrun = 0 | từ chu kỳ sau lệnh đọc | P4.5 |
| R17 | 4.6 | BAUD-02 | BAUD reset 115 200 | reset, phát 1 khung | độ rộng bit trên `tx` | 217 chu kỳ (±1 %) | sau start_tx | P3.1 |
| R18 | 4.2 | RX-10 | Đọc RXDATA khi rx_done = 0 | đọc RXDATA sau reset và sau lần đọc trước | `prdata`, `pslverr`, STAT | byte gần nhất (0 sau reset), `pslverr = 0`, cờ giữ 0 | khi đọc | D1.06 |

### 2.3 Giao tiếp APB và pstrb (mục 5.1)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R19 | 5.1 | APB-02 | `pready = 1` mọi lúc | toàn bộ test | `pready` | 1 | mọi chu kỳ sau reset | SVA `ap_pready_const` |
| R20 | 5.1 | APB-04 | `pslverr` chỉ ở pha truy cập | toàn bộ test | `pslverr` | 1 chỉ khi `psel && penable` | mọi chu kỳ | SVA `ap_pslverr_only_access` |
| R21 | 5.1 | APB-04 | `prdata` xác định ở pha truy cập | đọc | `prdata` | không có X/Z | pha truy cập | SVA `ap_prdata_known` |
| R22 | 5.1 | APB-03 | Thanh ghi đổi ở sườn kết thúc pha truy cập | ghi CFG rồi đọc ngay ở giao dịch kế | đọc lại | giá trị mới | giao dịch kế tiếp | D1.02 |
| R23 | 5.1 | APB-05 | `psel = 0` không có truyền | đặt `paddr`, `pwdata`, `pwrite` khi `psel = 0` | đọc lại các thanh ghi, STAT | không đổi; RXDATA không bị xoá | sau chuỗi | D1.05 |
| R24 | 5.1 | APB-06 | Chỉ byte có `pstrb[i] = 1` được ghi | ghi BAUD với `pstrb` = 0001, 0010, 0011; TXDATA, CFG, IER với 0001 | đọc lại | chỉ lane được chọn đổi | sau ghi | P1.3 |
| R25 | 5.1 | APB-07 | `pstrb = 0000` không đổi, không lỗi | ghi TXDATA, CFG, CTRL, BAUD, IER với 0000, cả khi bận | đọc lại, `pslverr`, `tx` | không đổi, `pslverr = 0`, không có khung | khi ghi và sau | P1.3, D2.04 |

### 2.4 pslverr (mục 5.2)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R26 | 5.2 E1 | ERR | Địa chỉ ngoài bảng | đọc, ghi 0x01C, 0x020, 0x100, 0xFFC | `pslverr`, `prdata` | `pslverr = 1`, đọc trả 0 | pha truy cập | P2.1, D2.08 |
| R27 | 5.2 E1 | ERR | Địa chỉ không căn 4 byte | 0x001, 0x002, 0x003, 0x009, 0x011 | `pslverr` | 1 | pha truy cập | P2.1, D2.08 |
| R28 | 5.2 E2 | ERR | Ghi RXDATA, STAT | ghi với `pstrb` = 1111 và 0000 | `pslverr`, đọc lại | 1; thanh ghi không đổi | pha truy cập | D2.01 |
| R29 | 5.2 E3 | TX-11 | Ghi TXDATA khi `tx_done = 0` | start_tx rồi ghi TXDATA ngay | `pslverr`, TXDATA, `tx` | 1; TXDATA không đổi; khung đang phát không đổi | pha truy cập, cuối khung | P2.2 |
| R30 | 5.2 E3 | TX-11 | Ghi `start_tx` khi `tx_done = 0` | start_tx hai lần liên tiếp | `pslverr`, `tx` | 1; chỉ có 1 khung | pha truy cập, sau khung | P2.2, D2.02 |
| R31 | 5.2 E3 | ERR-12 | E3 khi đang chờ `cts_n` | `cts_n = 1`, start_tx, ghi TXDATA | `pslverr` | 1 | pha truy cập | D2.02 |
| R32 | 5.2 E4 | ERR | Ghi CFG/BAUD khi TX bận | đang phát: ghi CFG `pstrb[0] = 1`, BAUD `pstrb[0]` hoặc `[1] = 1` | `pslverr`, đọc lại | 1; không đổi | pha truy cập | D2.03 |
| R33 | 5.2 E4 | ERR | Ghi CFG/BAUD khi `rx_busy = 1` | đang nhận khung | như trên | 1; không đổi | pha truy cập | D2.03 |
| R34 | 5.2 E5 | BAUD-06 | `div_int` sau khi ghi = 0 | ghi BAUD = 0; ghi lane 0 = 0 khi div_int[11:8] = 0 | `pslverr`, đọc BAUD | 1; BAUD không đổi | pha truy cập | P2.3, D2.06 |
| R35 | 5.2 E5 | BAUD-06 | Gộp lane khi tính div_int | div_int = 0x100, ghi lane 0 = 0 | `pslverr` | 0 (div_int = 0x100 ≠ 0) | pha truy cập | D2.06 |
| R36 | 5.2 | ERR-06 | Lệnh lỗi không đổi thanh ghi, không kích hoạt hành động | mọi lỗi E1–E5 | đọc lại 7 thanh ghi, `tx` | không đổi, không có khung | sau lệnh lỗi | D2.05 |
| R37 | 5.2 | ERR-07 | Ghi TXDATA, start_tx khi `rx_busy = 1`, `tx_done = 1` | đang nhận | `pslverr`, `tx` | 0; TX và RX cùng đúng | pha truy cập, sau khung | D2.04 |
| R38 | 5.2 | ERR-08 | Ghi CFG `pstrb[0] = 0`, BAUD `pstrb[1:0] = 00` khi bận | đang phát | `pslverr` | 0 | pha truy cập | D2.04 |
| R39 | 5.2 | ERR-09 | Ghi CTRL `pwdata[0] = 0` khi `tx_done = 0` | đang phát | `pslverr`, `tx` | 0; khung không đổi | pha truy cập | D2.04 |
| R40 | 5.2 | ERR-10 | Ghi IER, đọc mọi thanh ghi ở mọi trạng thái | rảnh, đang phát, đang nhận | `pslverr` | 0 | pha truy cập | D2.04 |
| R41 | 5.2, 6.5 | ERR-11 | `soft_rst` không bao giờ lỗi | ghi `soft_rst` khi bận, kèm `start_tx` (CTRL = 0x101) | `pslverr` | 0 | pha truy cập | D2.07 |
| R42 | 5.2 | APB-04 | `pslverr = 0` trong reset | `presetn = 0` | `pslverr` | 0 | trong reset | SVA `ap_pslverr_zero_in_reset` |

### 2.5 Bộ phát (mục 6.1, 6.3)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R43 | 6.1 | TX-01 | start_tx phát đúng 1 khung | ghi TXDATA, start_tx | `tx` (UartExtRx giải mã) | đúng 1 khung, dữ liệu khớp | sau khung | P3.1 |
| R44 | 6.1 | FRM-01 | Start = 0, dữ liệu LSB trước | dữ liệu `0x01`, `0x80`, ngẫu nhiên | `tx` | đúng thứ tự | trong khung | P3.1 |
| R45 | 6.1 | FRM-02 | N < 8 chỉ phát N bit thấp | N = 5, TXDATA = `0xFF` | `tx` | 5 bit 1, khung 7 bit | trong khung | D3.06 |
| R46 | 6.1 | FRM-03 | Parity chẵn/lẻ trên N bit | N = 5…8, E và O | bit parity | đúng định nghĩa | trong khung | D3.07 |
| R47 | 6.1 | FRM-04 | 1 hoặc 2 stop bit mức 1 | S = 1, 2 | `tx` | stop đúng số lượng, mức 1, mỗi bit 1 T_bit | cuối khung | P3.2 |
| R48 | 6.1 | FRM-05 | Đủ 24 dạng khung | 24 dạng, 115 200 | `tx` | 24/24 đúng | mỗi khung | D3.01 |
| R49 | 6.1 | BAUD-03 | 7 tốc độ bắt buộc, sai số ±1,0 % | 7 tốc độ, 8N1 | độ rộng bit trung bình đo từ sườn start | trong ±1,0 % | mỗi khung | D3.02 |
| R50 | 6.1 | BAUD-01 | Bit dài đúng 16·div_int + div_frac chu kỳ | BAUD có div_frac ≠ 0 (ví dụ D = 14,125 → 226 chu kỳ) | độ dài khung trên `tx` | đúng số chu kỳ × số bit (±1 chu kỳ) | mỗi khung | D3.05 |
| R51 | 6.1 | BAUD-04 | 3 tốc độ cộng điểm | 230 400, 460 800, 921 600 | `tx` | đúng dữ liệu, ±1,0 % | mỗi khung | D3.04 |
| R52 | 6.1 | TX-02 | start_tx với `pwdata[0] = 0` hoặc `pstrb[0] = 0` không phát | ghi CTRL tương ứng | `tx`, STAT | không có khung, `tx_done = 1` | 2 T_khung sau ghi | D3.10 |
| R53 | 6.1 | TX-07 | Ký tự liền nhau khi tx_done = 1 | chờ tx_done, ghi TXDATA, start_tx, lặp 8 lần | `tx` | 8 khung đúng thứ tự | mỗi khung | D3.08 |
| R54 | 6.1, 4.3 | TX-10 | `tx_dis = 1` không phát | CFG.tx_dis = 1, start_tx | `tx`, `pslverr`, STAT | `tx = 1`, `pslverr = 0`, không có khung | 2 T_khung | D3.09 |
| R55 | 6.3 | TX-05 | `tx_done` xuống 0 ở chu kỳ sau start_tx | start_tx, đọc STAT ngay giao dịch kế | STAT.tx_done | 0 | giao dịch đọc ngay sau | D3.12 |
| R56 | 6.3 | TX-06 | `tx_done` lên 1 ở cuối stop bit cuối, ≤ 2 chu kỳ | S = 1 và S = 2 | thời điểm `tx_done` lên so với cuối stop bit đo trên `tx` | trễ ≤ 2 chu kỳ pclk (cộng độ trễ đọc APB) | cuối khung | P3.2 |
| R57 | 6.3 | TX-08 | `cts_n = 1` trước start_tx thì chờ | `cts_n = 1`, start_tx, giữ 5 T_bit, rồi `cts_n = 0` | `tx`, STAT | `tx = 1`, `tx_done = 0` khi chờ; phát sau khi `cts_n = 0` | trong lúc chờ, sau khi thả | P3.3 |
| R58 | 6.3 | TX-09 | `cts_n` lên 1 giữa khung không dừng khung | `cts_n` lên 1 ở bit dữ liệu thứ 3 | `tx` | khung phát đủ, dữ liệu đúng | cuối khung | P3.3 |

### 2.6 Bộ thu (mục 6.2)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R59 | 6.2 | RX-01 | Nhận đúng 24 dạng, δ = 0 | UartExtTx phát 24 dạng ở 115 200 | RXDATA, STAT | byte đúng, không cờ lỗi | sau rx_done | D4.01 |
| R60 | 6.2 | RX-11 | Bên phát lệch ±2,0 % | 24 dạng × 7 tốc độ × δ ∈ {−2, 0, +2} % | RXDATA, STAT | đúng, không cờ lỗi | sau rx_done | D4.02 |
| R61 | 6.2 | RX-12 | Lệch ±3,0 % (cộng điểm) | khung dài nhất (n = 12), δ = ±3 % | RXDATA, STAT | đúng | sau rx_done | D4.03 |
| R62 | 6.2 | RX-05 | Xung thấp < 0,4 bit không tạo khung | `rx = 0` trong 0,30 và 0,39 T_bit | STAT.rx_busy, rx_done | 0 sau 1 khung thời gian | 1 T_khung sau xung | P4.2 |
| R63 | 6.2 | RX-04 | Start hợp lệ thì `rx_busy = 1` | khung thường | STAT.rx_busy | 1 sau giữa start bit | giữa khung | D4.10 |
| R64 | 6.2 | RX-06 | `rx_done` lên ≤ 1 bit sau mẫu stop bit cuối, đồng thời `rx_busy = 0` | khung S = 1 và S = 2 | `rts_n` (đổi cùng rx_done), STAT | trễ ≤ 1 T_bit từ giữa stop bit cuối | cuối khung | D4.10 |
| R65 | 6.2 | RX-03 | Parity trên N bit nhận | N = 5…8, E/O, đúng và sai parity | STAT.parity_err | đúng theo tiêm lỗi | sau rx_done | P4.3, D4.04 |
| R66 | 6.2 | 9.4 | `parity_err` vẫn cho dữ liệu vào RXDATA | sai parity | RXDATA, rx_done | byte đúng, rx_done = 1 | sau rx_done | P4.3 |
| R67 | 6.2 | 9.4 | `frame_err` khi stop bit 1 = 0 | tiêm lỗi stop 1 | STAT.frame_err | 1, rx_done = 1 | sau rx_done | P4.4 |
| R68 | 6.2 | 9.4 | `frame_err` khi stop bit 2 = 0 (S = 2) | tiêm lỗi chỉ stop 2 | STAT.frame_err | 1 | sau rx_done | D4.04 |
| R69 | 6.2 | RX-13 | Khung nối liền, bên phát nhanh 2 % | 16 khung liên tiếp không nghỉ, δ = +2 %; đọc RXDATA giữa các khung | RXDATA | đủ 16 byte đúng, không bỏ start | mỗi khung | D4.06 |
| R70 | 6.2, 4.3 | RX-14 | `rx_dis = 1` không nhận | CFG.rx_dis = 1, phát khung | STAT | rx_busy = 0, rx_done = 0 | sau 1 T_khung | D4.07 |
| R71 | 6.2 | BAUD-04 | Nhận ở 3 tốc độ cộng điểm | 230 400 … 921 600, δ = 0 và ±2 % | RXDATA | đúng | sau rx_done | D4.08 |
| R72 | 6.2 | RX-09 | Đọc RXDATA đúng chu kỳ byte mới vừa nhận xong | căn thời điểm đọc trùng rx_done | `prdata`, RXDATA kế, STAT | không mất byte; overrun = 0 | quanh rx_done | D4.09 |

### 2.7 Overrun và rts_n (mục 6.2, 6.4)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R73 | 6.2 | 9.4 | Overrun khi khung 2 tới lúc rx_done = 1 | 2 khung, không đọc RXDATA | STAT, RXDATA | overrun = 1, RXDATA = byte 1, rx_done = 1 | sau khung 2 | P5.1 |
| R74 | 6.2 | RX-08 | Đọc RXDATA xoá overrun | đọc RXDATA sau overrun | STAT | overrun = 0 | chu kỳ sau đọc | P5.1, P4.5 |
| R75 | 6.4 | FC-02 | `rx_done` lên thì `rts_n = 1`; đọc RXDATA thì về 0 | nhận 1 khung, không đọc, rồi đọc | `rts_n` | 1 từ chu kỳ rx_done lên; 0 sau đọc | quanh rx_done và lệnh đọc | P5.2 |
| R76 | 6.4 | FC-03 | `rx_dis = 1` thì `rts_n = 1` | CFG.rx_dis = 1/0 | `rts_n` | 1 / 0 | sau ghi CFG | P5.2, D5.02 |
| R77 | 6.4 | FC-05 | `rts_n = 1` trong reset cứng và mềm | presetn = 0; soft_rst | `rts_n` | 1 trong reset | trong reset | P1.1, D5.03 |

### 2.8 Reset mềm (mục 6.5)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R78 | 6.5 | SRST-02 | soft_rst đưa thanh ghi về reset | ghi TXDATA, CFG, BAUD, IER khác reset, rồi soft_rst | đọc 7 thanh ghi | đúng giá trị reset | sau 2 chu kỳ | P6.2 |
| R79 | 6.5 | SRST-03 | Huỷ khung đang phát | soft_rst giữa khung TX | `tx`, STAT | `tx = 1` ngay, `tx_done = 1`, phần còn lại không xuất hiện | sau soft_rst | P3.4 |
| R80 | 6.5 | SRST-04 | Huỷ khung đang nhận | soft_rst giữa khung RX | STAT | rx_busy = 0, không có rx_done từ khung đó | sau 1 T_khung | D6.06 |
| R81 | 6.5 | SRST-05 | `rts_n = 1` khi soft_rst tác động | soft_rst | `rts_n` | 1 | trong 2 chu kỳ reset | P6.2 |
| R82 | 6.5 | SRST-06 | Xong trong 2 chu kỳ; APB đúng từ chu kỳ 3 | soft_rst, 2 chu kỳ idle, ghi/đọc ngay | đọc lại | kết quả đúng | chu kỳ thứ 3 | D6.08 |
| R83 | 6.5 | SRST-07 | Bit tự về 0 | soft_rst rồi phát khung, không ghi lại 0 | `tx`, CTRL | UART hoạt động; CTRL đọc 0 | sau soft_rst | D6.08 |
| R84 | 6.5 | SRST-09 | `soft_rst` ưu tiên hơn `start_tx` | CTRL = 0x101, `pstrb = 0011`, khi rảnh và khi bận | `tx`, `pslverr` | không có khung, `pslverr = 0` | sau ghi | D2.07 |

### 2.9 Ngắt (mục 7)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R85 | 7 | IRQ-01 | Ngắt tx_done_ie | IER = 1, phát khung | `irq` | 0 khi phát, 1 khi xong | trong, sau khung | P6.1 |
| R86 | 7 | IRQ-06 | Bật tx_done_ie khi tx_done = 1 → irq lên ngay | reset, ghi IER = 1 | `irq` | 1 trong ≤ 2 chu kỳ | sau ghi IER | D6.04 |
| R87 | 7 | IRQ-07 | Bật tx_done_ie sau start_tx → irq 0, lên khi hết khung | start_tx, ghi IER = 1 | `irq` | 0 tới hết khung, rồi 1 | trong, sau khung | D6.04 |
| R88 | 7 | IRQ-04 | rx_done_ie: đọc RXDATA → irq về 0 | IER = 2, nhận khung, đọc | `irq` | 1 rồi 0 | quanh rx_done, sau đọc | D6.01 |
| R89 | 7 | IRQ-01 | err_ie cho từng nguồn lỗi | IER = 4; parity, frame, overrun | `irq` | 1 cho mỗi nguồn | sau khung lỗi | D6.02 |
| R90 | 7 | IRQ-01 | IER = 0 thì irq = 0 | mọi sự kiện | `irq` | 0 | suốt test | D6.03, SVA đội `ap_irq_off` |
| R91 | 7 | IRQ-02 | irq là mức, giữ tới khi hết điều kiện | rx_done_ie, không đọc trong 3 T_khung | `irq` | giữ 1 | suốt khoảng | D6.05 |
| R92 | 7 | IRQ-03 | irq đổi ≤ 2 chu kỳ | đo trễ từ sự kiện quan sát được (ghi IER, đọc RXDATA) | `irq` | ≤ 2 chu kỳ | sau sự kiện | D6.05 |

### 2.10 Song công (mục 1, 6)

| ID | Mục | REQ | Yêu cầu | Kích thích | Quan sát | Kỳ vọng | Thời điểm kiểm | Test |
|---|---|---|---|---|---|---|---|---|
| R93 | 1, 6 | ERR-07 | TX và RX chạy đồng thời | 100 ký tự mỗi chiều, 115 200, 8N1 | `tx`, RXDATA | đủ, đúng, không lỗi | toàn test | P7.1 |
| R94 | 1, 6 | — | Song công dài | 1 000 ký tự mỗi chiều | như trên | đủ, đúng | toàn test | D7.01 |
| R95 | 1, 6.4 | FC-01 | Song công có điều khiển luồng | UartExtTx chỉ phát khi `rts_n = 0`; đọc RXDATA chậm | RXDATA, overrun | không overrun, không mất byte | toàn test | D7.03 |

---

## 3. Testplan

### 3.1 Phân nhóm và trọng số

| Nhóm | Nội dung | Mục đặc tả | Test ẩn (H) | Trọng số phần A | Test P | Test đội (D) |
|---|---|---|---|---|---|---|
| G1 | reset, đọc ghi thanh ghi, bit rfu, pstrb | 2, 4, 5.1 | 12 | 6 | 3 | 9 |
| G2 | pslverr E1–E5, thanh ghi không đổi khi lỗi | 5.2 | 10 | 5 | 3 | 8 |
| G3 | TX: 24 khung × 7 tốc độ, ±1,0 %, cts_n, tx_dis | 4.3, 6.1, 6.3 | 30 | 9 | 4 | 18 |
| G4 | RX: 24 khung × 7 tốc độ × δ ±2,0 %, nhiễu, cờ lỗi, rx_dis | 6.2 | 36 | 10 | 5 | 16 |
| G5 | overrun, rts_n | 6.2, 6.4 | 8 | 4 | 2 | 4 |
| G6 | irq, IER, soft_rst giữa khung | 6.5, 7 | 8 | 3 | 2 | 8 |
| G7 | song công 1 000 ký tự | 1, 6 | 4 | 3 | 1 | 3 |
| **Tổng** | | | **108** | **40** | **20** | **66** |

D3.03 và D4.02 mỗi mã tách thành 7 test theo tốc độ (hậu tố a…g = 2 400 … 115 200), nên được đếm 7 lần trong cột Test đội.

Điểm phần A ước tính: `A = Σ w_g · đạt_g / số test_g`, tính riêng cho từng seed.

### 3.2 Mẫu mô tả một test

Mỗi test có tệp `tests/t_<mã>.sv`. Ba dòng chú thích đầu tệp chép từ testplan:

```systemverilog
// <mã> — spec mục <x.y>: <nội dung kiểm>
// Nội dung kiểm: <tóm tắt kích thích>
// Tiêu chí đạt: <điều kiện PASS>
task automatic t_<mã>();
  set_watchdog(<ns>);
  tb_start();
  ...
endtask
```

Các trường của một dòng testplan: **Mã · Nhóm · Mục · Yêu cầu (R) · Cấu hình (khung, tốc độ, δ) · Kích thích · Điểm kiểm · Tiêu chí đạt · Watchdog**.

---

### 3.3 Nhóm G1: reset, thanh ghi, pstrb

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P1.1** | 2 | R02, R03, R05, R77 | — | giữ `presetn = 0`, nhả reset | trong reset: `tx = 1`, `rts_n = 1`, `irq = 0`, `pslverr = 0`, `pready = 1`; sau reset: `tx = 1`, `irq = 0`, `rts_n` về 0 | mọi check đúng |
| **P1.2** | 4 | R06 | — | sau reset đọc 7 địa chỉ | TXDATA, RXDATA, CFG, CTRL, IER = 0; STAT = `0x1`; BAUD = `0x900D` | 7 giá trị đúng, `pslverr = 0` |
| **P1.3** | 5.1 | R24, R25 | — | ghi TXDATA, CFG, BAUD, IER theo từng lane; ghi `pstrb = 0000` | chỉ lane có `pstrb = 1` đổi; `0000` không đổi, không lỗi | đọc lại khớp RegModel |
| D1.01 | 4 | R08 | — | ghi `0xFFFF_FFFF` vào TXDATA, CFG, IER; BAUD = `0xFFFF_FFFF` | đọc lại: TXDATA = `0xFF`, CFG = `0x7F`, IER = `0x7`, BAUD = `0xFFFF` | rfu = 0 ở mọi thanh ghi |
| D1.02 | 4, 5.1 | R07, R22 | rảnh | ghi mẫu `0x55`, `0xAA`, 20 giá trị ngẫu nhiên; đọc ngay giao dịch kế | đúng giá trị ghi | RegModel khớp |
| D1.03 | 4.5 | R13 | — | CFG.tx_dis/rx_dis = 00, 01, 10, 11 | STAT[4] = CFG[5], STAT[5] = CFG[6] | 4/4 đúng |
| D1.04 | 4.4 | R12 | — | ghi `start_tx = 1` rồi đọc CTRL; ghi `soft_rst = 1` rồi đọc CTRL | CTRL = 0 | 0 ở cả hai |
| D1.05 | 5.1 | R23 | có ký tự chưa đọc trong RXDATA | lái `paddr`, `pwdata`, `pwrite` với `psel = 0` nhiều chu kỳ | đọc lại 7 thanh ghi; STAT.rx_done | không đổi; rx_done vẫn 1 |
| D1.06 | 4.2 | R18 | — | đọc RXDATA sau reset; nhận 1 byte, đọc 2 lần | lần 1: 0; lần 3: byte cũ, `pslverr = 0`, cờ 0 | đúng |
| D1.07 | 4.1 | R09 | 5N1 | ghi TXDATA = `0xFF`, đọc lại | `0xFF` | đúng |
| D1.08 | 2 | R04 | 8N1 115 200 | start_tx, kéo `presetn = 0` giữa khung, không trùng sườn `pclk` | `tx = 1`, `rts_n = 1`, `irq = 0` ngay sau sườn xuống `presetn` | đúng trước sườn `pclk` kế tiếp |
| D1.09 | 5.1 | R24 | — | BAUD: ghi lane 1 rồi lane 0 riêng; CTRL lane 1 (soft_rst) với lane 0 = 0 | giá trị gộp đúng; start_tx không bị kích | đúng |

### 3.4 Nhóm G2: pslverr

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P2.1** | 5.2 E1 | R26, R27 | — | đọc/ghi địa chỉ ngoài bảng và không căn 4 byte | `pslverr = 1`, đọc trả 0 | mọi địa chỉ đúng |
| **P2.2** | 5.2 E3 | R29, R30 | 8N1 115 200 | start_tx; khi tx_done = 0 ghi TXDATA, ghi start_tx | `pslverr = 1`; TXDATA không đổi; đúng 1 khung | đúng |
| **P2.3** | 5.2 E5 | R34 | — | ghi BAUD mà div_int sau ghi = 0 | `pslverr = 1`; BAUD giữ giá trị cũ | đúng |
| D2.01 | 5.2 E2 | R28 | — | ghi RXDATA, STAT với `pstrb` = 1111, 0001, 0000 | `pslverr = 1`; đọc lại không đổi | đúng |
| D2.02 | 5.2 E3 | R30, R31 | `cts_n = 1` | start_tx (chờ cts_n), ghi TXDATA, ghi CTRL = 1 | `pslverr = 1` cả hai; sau khi thả cts_n chỉ 1 khung | đúng |
| D2.03 | 5.2 E4 | R32, R33 | đang phát; đang nhận | ghi CFG `pstrb = 0001`; BAUD `pstrb` = 0001, 0010, 0011 | `pslverr = 1`; không đổi | đúng ở cả TX bận và rx_busy |
| D2.04 | 5.2 | R25, R37–R40 | đang phát, đang nhận | ghi CFG `pstrb = 0010`, BAUD `pstrb = 0100`, CTRL `pwdata = 0`, IER, đọc mọi thanh ghi; khi rx_busy: ghi TXDATA + start_tx | `pslverr = 0`; khung TX và RX đúng | không lỗi sai |
| D2.05 | 5.2 | R36 | đang phát | thực hiện lần lượt E1–E5, đọc lại 7 thanh ghi sau mỗi lỗi | thanh ghi khớp RegModel; không có khung phụ trên `tx` | đúng |
| D2.06 | 5.2 E5 | R34, R35 | — | (a) BAUD = `0x0000`; (b) div_int = 0x00D, ghi lane 0 = 0; (c) div_int = 0x100, ghi lane 0 = 0; (d) ghi lane 1 chỉ đổi div_frac | (a), (b): lỗi; (c), (d): không lỗi | đúng |
| D2.07 | 5.2, 6.5 | R41, R84 | rảnh và đang phát | ghi CTRL = `0x100`; CTRL = `0x101` `pstrb = 0011` | `pslverr = 0`; không có khung mới; khung đang phát bị huỷ | đúng |
| D2.08 | 5.2 E1 | R26, R27 | — | 0x001, 0x002, 0x003, 0x01C, 0x020, 0x100, 0xFFC (đọc và ghi) | `pslverr = 1`; `prdata = 0` | đúng |

### 3.5 Nhóm G3: bộ phát

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P3.1** | 6.1, 4.3 | R17, R43, R44 | 8N1, 8E1, 115 200 | 3 mẫu dữ liệu mỗi khung | UartExtRx giải mã đúng; độ rộng bit trong ±1,0 % | 6/6 khung đúng |
| **P3.2** | 6.3 | R14, R47, R56 | 8N1, 8N2 | start_tx, đọc STAT liên tục | `tx_done` lên ở cuối stop bit cuối, ≤ 2 chu kỳ | đúng cho 1 và 2 stop |
| **P3.3** | 6.3 | R57, R58 | 8N1 115 200 | (a) `cts_n = 1` trước start_tx rồi thả; (b) `cts_n` lên 1 giữa khung | (a) `tx = 1`, `tx_done = 0` khi chờ, phát sau khi thả; (b) khung đủ | đúng |
| **P3.4** | 6.5 | R79 | 8N1 115 200 | soft_rst ở bit dữ liệu thứ 4 | `tx = 1` ngay; `tx_done = 1`; không còn bit nào của khung | đúng |
| D3.01 | 6.1 | R48 | 24 dạng, 115 200, δ = 0 | 4 dữ liệu ngẫu nhiên mỗi dạng | dữ liệu, parity, số stop đúng | 96/96 khung |
| D3.02 | 6.1 | R49 | 8N1, 7 tốc độ bắt buộc | 2 khung mỗi tốc độ | độ rộng bit trung bình trong ±1,0 % | 7/7 tốc độ |
| D3.03a…g | 6.1 | R48, R49 | 24 dạng × 1 tốc độ mỗi test (2 400 … 115 200) | 1 khung mỗi dạng ở tốc độ thấp, 3 khung ở tốc độ cao | như D3.01 + ±1,0 % | 24/24 dạng mỗi tốc độ |
| D3.04 | 6.1 | R51 | 8N1, 8E2; 230 400, 460 800, 921 600 | 4 khung mỗi tổ hợp | dữ liệu đúng, ±1,0 % | đúng (cộng điểm) |
| D3.05 | 6.1 | R50 | BAUD = `0x200E` (D = 14,125) và `0xB001` (D = 1,6875) | 2 khung 8N1 | độ dài khung = 10 × 226 và 10 × 27 chu kỳ (±1 chu kỳ) | đúng |
| D3.06 | 6.1, 4.3 | R11, R45 | 5N1 (CFG reset), 6N1, 7N1 | TXDATA = `0xFF`, `0xE0` | chỉ N bit thấp được phát; độ dài khung đúng | đúng |
| D3.07 | 6.1 | R46 | N = 5…8, E và O | dữ liệu có số bit 1 chẵn và lẻ | bit parity đúng | 16/16 trường hợp |
| D3.08 | 6.1 | R53 | 8N1 115 200 | 8 ký tự liên tiếp, mỗi lần chờ tx_done | đúng thứ tự, không ký tự thừa | 8/8 |
| D3.09 | 6.1, 4.3 | R54 | 8N1 | tx_dis = 1, start_tx; rồi tx_dis = 0, start_tx | lần 1: không khung, `pslverr = 0`; lần 2: có khung | đúng |
| D3.10 | 6.1 | R52 | 8N1 | ghi CTRL `pwdata = 0`, `pstrb = 0001`; CTRL `pwdata = 1`, `pstrb = 0010` | không có khung, `tx_done = 1` | đúng |
| D3.11 | 6.1, 5.2 | R29 | 8N1 | đang phát `0xA5`, ghi TXDATA = `0x3C` (E3) | khung trên `tx` vẫn là `0xA5`; không có khung thứ hai | đúng |
| D3.12 | 6.3 | R55 | 8N1 | start_tx, đọc STAT ngay giao dịch kế | `tx_done = 0` | đúng |

### 3.6 Nhóm G4: bộ thu

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P4.1** | 6.2 | R59 | 115 200, δ = 0, 8 khung dạng ngẫu nhiên | UartExtTx phát | RXDATA, STAT qua Scoreboard | 8/8 đúng, không cờ lỗi |
| **P4.2** | 6.2 | R62 | 115 200, đường nghỉ | xung thấp 0,30 và 0,39 T_bit | `rx_busy = 0`, `rx_done = 0` sau 1 khung thời gian | không có khung |
| **P4.3** | 6.2 | R65, R66 | 8E1, 8O1 | 1 khung sai parity, 1 khung đúng mỗi kiểu | parity_err đúng theo tiêm lỗi; dữ liệu vẫn vào RXDATA | đúng |
| **P4.4** | 6.2 | R67 | 8N1 | stop bit = 0 | frame_err = 1, rx_done = 1 | đúng |
| **P4.5** | 4.5, 6.2 | R16, R74 | 8E1 | khung lỗi parity + stop, thêm khung gây overrun; đọc RXDATA | 4 cờ xoá từ chu kỳ sau lệnh đọc | đúng |
| D4.01 | 6.2 | R59 | 24 dạng, 115 200, δ = 0 | 4 khung mỗi dạng | byte đúng, không cờ | 96/96 |
| D4.02a…g | 6.2 | R60 | 24 dạng × 1 tốc độ mỗi test × δ ∈ {−2, 0, +2} % | 1–3 khung mỗi tổ hợp | đúng, không cờ lỗi | 72/72 tổ hợp mỗi tốc độ |
| D4.03 | 6.2 | R61 | 8E2, 8N1, 5N1; 115 200; δ = ±3,0 % | 8 khung mỗi tổ hợp | đúng | đúng (cộng điểm) |
| D4.04 | 6.2 | R65, R68 | N = 5…8 × E/O; 8N2 | sai parity ở mọi N; khung 8N2 chỉ sai stop 2 | parity_err đúng; frame_err = 1 khi stop 2 = 0 | đúng |
| D4.05 | 4.2 | R10 | 5N1, 6N1, 7N1 | dữ liệu toàn 1 | RXDATA[7:N] = 0 | đúng |
| D4.06 | 6.2 | R69 | 8N1, 115 200, δ = +2 % | 16 khung nối liền; đọc RXDATA sau mỗi rx_done | 16 byte đúng, không overrun | đúng |
| D4.07 | 6.2, 4.3 | R70 | 8N1 | rx_dis = 1, phát 2 khung; rx_dis = 0, phát 1 khung | lần 1: rx_busy = 0, rx_done = 0; lần 2 nhận đúng | đúng |
| D4.08 | 6.2 | R71 | 8N1; 230 400, 460 800, 921 600; δ = 0, ±2 % | 4 khung mỗi tổ hợp | đúng | đúng (cộng điểm) |
| D4.09 | 6.2 | R72 | 8N1 115 200 | khung 1 nhận xong; đọc RXDATA đúng chu kỳ khung 2 kết thúc (căn theo thời gian phát) | `prdata` = byte 1; sau đó RXDATA = byte 2, rx_done = 1, overrun = 0 | không mất byte |
| D4.10 | 6.2, 4.5 | R15, R63, R64 | 8N1, 8N2 | phát khung, đọc STAT liên tục | rx_busy = 1 giữa khung; rx_done lên ≤ 1 T_bit sau giữa stop bit cuối, cùng lúc rx_busy = 0 | đúng |

### 3.7 Nhóm G5: overrun và rts_n

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P5.1** | 6.2 | R73, R74 | 8N1 115 200 | 2 khung, không đọc RXDATA | overrun = 1; RXDATA = byte 1; rx_done = 1; đọc xoá overrun | đúng |
| **P5.2** | 6.4 | R75, R76 | 8N1 | rx_dis 0/1; nhận 1 khung, không đọc, rồi đọc | `rts_n` theo rx_dis và rx_done; về 0 sau đọc RXDATA | đúng |
| D5.01 | 6.2 | R73 | 8N1 | 3 khung không đọc | RXDATA vẫn là byte 1; overrun = 1 | đúng |
| D5.02 | 6.4 | R76 | — | đổi rx_dis khi rx_done = 0 và khi rx_done = 1 | `rts_n` = 1 khi rx_dis = 1 hoặc rx_done = 1 | 4 tổ hợp đúng |
| D5.03 | 6.4, 6.5 | R77, R81 | — | soft_rst khi `rts_n = 0` | `rts_n = 1` trong 2 chu kỳ reset, về 0 sau đó | đúng |
| D5.04 | 6.2, 7 | R73, R89 | 8N1, IER = 4 | gây overrun | `irq = 1`; đọc RXDATA → `irq = 0` | đúng |

### 3.8 Nhóm G6: irq, IER, soft_rst

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P6.1** | 7 | R85 | IER = 1 | start_tx | `irq = 0` khi phát; `irq = 1` khi xong | đúng |
| **P6.2** | 6.5 | R78, R81 | CFG, BAUD, IER, TXDATA ≠ reset | soft_rst | 4 thanh ghi về reset; `tx = 1`, `rts_n = 1` | đúng |
| D6.01 | 7 | R88 | IER = 2 | nhận khung, đọc RXDATA | `irq` 1 khi rx_done; 0 sau đọc | đúng |
| D6.02 | 7 | R89 | IER = 4 | lần lượt: sai parity, sai stop, overrun | `irq = 1` cho từng nguồn; về 0 sau đọc RXDATA | 3/3 |
| D6.03 | 7 | R90 | IER = 0 | phát, nhận, gây lỗi | `irq = 0` suốt test | đúng |
| D6.04 | 7 | R86, R87 | — | (a) ghi IER = 1 khi rảnh; (b) start_tx rồi ghi IER = 1 | (a) `irq` lên ≤ 2 chu kỳ; (b) `irq = 0` tới hết khung rồi lên 1 | đúng |
| D6.05 | 7 | R91, R92 | IER = 2 | nhận khung, chờ 3 T_khung không đọc; đọc | `irq` giữ 1; về 0 ≤ 2 chu kỳ sau lệnh đọc | đúng |
| D6.06 | 6.5 | R80 | 8N1 | soft_rst giữa khung RX | rx_busy = 0; không có rx_done từ khung đó | đúng |
| D6.07 | 6.5 | R84 | đang phát | CTRL = `0x101` `pstrb = 0011` | khung bị huỷ, không có khung mới, `pslverr = 0` | đúng |
| D6.08 | 6.5 | R82, R83 | — | soft_rst, 2 chu kỳ idle, ghi CFG, đọc lại, phát khung | ghi/đọc ở chu kỳ 3 đúng; khung phát bình thường; CTRL đọc 0 | đúng |

### 3.9 Nhóm G7: song công

| Mã | Mục | R | Cấu hình | Kích thích | Điểm kiểm | Tiêu chí đạt |
|---|---|---|---|---|---|---|
| **P7.1** | 1, 6 | R93 | 8N1 115 200 | 100 ký tự mỗi chiều đồng thời | Scoreboard hai chiều | 200/200 đúng, không cờ lỗi |
| D7.01 | 1, 6 | R94 | 8N1 115 200 | 1 000 ký tự mỗi chiều | như trên | 2 000/2 000 |
| D7.02 | 1, 6 | R94 | 8E2 57 600, δ = −2 % phía RX | 200 ký tự mỗi chiều | như trên | đúng |
| D7.03 | 1, 6.4 | R95 | 8N1 115 200 | UartExtTx chỉ phát khi `rts_n = 0`; CPU đọc RXDATA chậm ngẫu nhiên | không overrun, không mất byte | đúng |

---

## 4. Assertion cấp cổng (bước 5)

`tb_checker` nối với cổng DUT trong `tb_top` và chạy suốt mọi test. Assertion vi phạm làm test FAIL.

### 4.1 Assertion có sẵn trong khung

| Tên | Thuộc tính | Phía | R |
|---|---|---|---|
| `ap_pready_const` | `pready === 1` | completer | R19 |
| `ap_pslverr_only_access` | `pslverr \|-> psel && penable` | completer | R20 |
| `ap_pslverr_zero_in_reset` | `!presetn \|-> !pslverr` | completer | R42 |
| `ap_prdata_known` | `psel && penable \|-> !$isunknown(prdata)` | completer | R21 |
| `ap_reset_outputs` | `$rose(presetn) \|-> tx && rts_n && !irq` | completer | R03 |
| `ap_rts_eq` | `rts_n` khớp rx_dis, rx_done của lần đọc STAT gần nhất | completer | R75, R76 |
| `ap_penable_after_psel` | `penable \|-> psel && $past(psel)` | master | — |
| `ap_stable_in_access` | `paddr`, `pwrite`, `pwdata`, `pstrb` ổn định từ setup sang access | master | — |
| `ap_psel_hold` | `psel && !penable \|=> psel` | master | — |

### 4.2 Assertion đề xuất của đội

Mỗi assertion ghi mục đặc tả trong chú thích. `ier_q`, `cfg_q` là bản sao testbench cập nhật sau mỗi lệnh ghi thành công.

| Tên | Thuộc tính | Mục | R |
|---|---|---|---|
| `ap_irq_off` | `(ier_q == 3'b000) \|-> ##[0:2] !irq` | 7 | R90 |
| `ap_tx_idle_when_dis` | `cfg_q.tx_dis && tx_done_q \|-> tx` | 6.1 | R54 |
| `ap_rts_when_rxdis` | `cfg_q.rx_dis \|-> ##[0:2] rts_n` | 6.4 | R76 |
| `ap_tx_idle_in_reset` | `!presetn \|-> tx && rts_n && !irq` | 2 | R02 |
| `ap_no_err_on_ier` | ghi IER ở pha truy cập `\|-> !pslverr` | 5.2 | R40 |
| `ap_no_err_on_softrst` | ghi CTRL có `pstrb[1] && pwdata[8]` ở pha truy cập `\|-> !pslverr` | 5.2, 6.5 | R41 |
| `ap_err_unmapped` | truy cập địa chỉ ngoài bảng hoặc không căn 4 byte ở pha truy cập `\|-> pslverr` | 5.2 E1 | R26, R27 |
| `ap_err_ro_write` | ghi 0x04 hoặc 0x10 ở pha truy cập `\|-> pslverr` | 5.2 E2 | R28 |

---

## 5. Ma trận truy vết

### 5.1 Yêu cầu → test

| Khoảng R | Mục | Test |
|---|---|---|
| R01–R05 | 2 | P1.1, D1.08, mọi test (biên dịch) |
| R06–R18 | 4 | P1.2, P1.3, P3.1, P3.2, P4.5, D1.01–D1.07, D3.06, D4.05, D4.10 |
| R19–R25 | 5.1 | P1.3, D1.02, D1.05, D1.09, D2.04, 3 SVA completer |
| R26–R42 | 5.2 | P2.1–P2.3, D2.01–D2.08, SVA `ap_pslverr_zero_in_reset` |
| R43–R58 | 6.1, 6.3 | P3.1–P3.3, D3.01–D3.12 |
| R59–R72 | 6.2 | P4.1–P4.5, D4.01–D4.10 |
| R73–R77 | 6.2, 6.4 | P5.1, P5.2, D5.01–D5.04, SVA `ap_rts_eq` |
| R78–R84 | 6.5 | P3.4, P6.2, D2.07, D6.06–D6.08 |
| R85–R92 | 7 | P6.1, D5.04, D6.01–D6.05, SVA `ap_irq_off` |
| R93–R95 | 1, 6 | P7.1, D7.01–D7.03 |

Kiểm tra hoàn tất bước 2: mỗi dòng R ở mục 2 trỏ tới ít nhất một test. Nhóm G nào chưa có test thì bổ sung.

### 5.2 Độ phủ chức năng (covergroup)

| Covergroup | Điểm phủ | Mục tiêu |
|---|---|---|
| `cg_tx_frame` | data_bits × parity × stop × chỉ số tốc độ | 24 × 7 = 168 bin (thêm 72 bin cộng điểm) |
| `cg_rx_frame` | data_bits × parity × stop × tốc độ × δ | 24 × 7 × 3 = 504 bin |
| `cg_err` | E1, E2, E3, E4, E5 × trạng thái (rảnh, TX bận, rx_busy, chờ cts_n) | đủ tổ hợp hợp lệ |
| `cg_rx_flag` | parity_err, frame_err (stop 1, stop 2), overrun | 4 bin |
| `cg_irq` | nguồn irq (tx_done, rx_done, parity, frame, overrun) × IER bit | 5 bin chính |
| `cg_srst` | soft_rst khi rảnh, TX bận, rx_busy, kèm start_tx | 4 bin |

---

## 6. Kế hoạch chạy và tiêu chí hoàn tất

### 6.1 Lệnh chạy (bước 6)

```bash
# trong public-tests/, RTL của đội ở ../rtl/*.v
source ~/tools/env.sh
make sim TEST=P1.1                          # một test, seed 1
make sim TEST=P3.1 SEED=7                   # đổi seed
make regress SUITE=public SEEDS="1 7 2026"  # 20 test P × 3 seed
make regress SUITE=doi SEEDS="1 7 2026"     # bộ test của đội (suites/doi.txt)
make regress RTL=tb/stub/apb_uart.v         # tự kiểm khung: mọi test phải FAIL trên module rỗng
```

Xem dạng sóng khi FAIL:

```bash
cd run_P4.3_1
vsim -c -lib work tb_top +TEST=P4.3 +SEED=1 -suppress 2685,2718 \
     -wlf wave.wlf -do "log -r /*; run -all; quit -f"
vsim -view wave.wlf
```

Quy trình gỡ lỗi: tìm dòng `ERR` đầu tiên trong `sim.log`, mở dạng sóng tại thời điểm đó, so với hành vi mục đặc tả mô tả. Dòng `watchdog` thường do DUT không phát hoặc không nhận khung.

### 6.2 Độ phủ mã (bước 7, phần D1)

```bash
make regress SUITE=doi COV=1
make cov            # merged.ucdb: statement, branch, FSM state theo module
```

- Công thức: D1 = 6 × min(cov, 95 %) / 95 %, với cov là trung bình statement, branch và FSM state.
- Mục tiêu: **≥ 95 %** mỗi loại. Dòng nào chưa phủ thì thêm test hoặc giải thích lý do (ví dụ nhánh không thể xảy ra).

### 6.3 Tự cài lỗi (bước 7, phần D2)

Chép RTL sang thư mục khác, cài một lỗi, chạy bộ test của đội, ghi test phát hiện đầu tiên.

```bash
cp -r ../rtl ../rtl_m1
make regress SUITE=doi RTL="$(ls ../rtl_m1/*.v)" RUNTAG=_m1
```

| Mutant | Mục | Lỗi cài | Test dự kiến phát hiện | Test phát hiện thực tế |
|---|---|---|---|---|
| M1 | 4.3 | đảo nghĩa `parity_type` (chẵn ↔ lẻ) | D3.07, P4.3 | |
| M2 | 4.3 | `data_bits = 00` hiểu thành 6 bit | D3.06, D4.05 | |
| M3 | 4.5 | STAT[4] không theo CFG[5] | D1.03 | |
| M4 | 4.5 | đọc RXDATA không xoá `frame_err` | P4.5 | |
| M5 | 5.1 | bỏ qua `pstrb[1]` khi ghi BAUD | P1.3, D1.09 | |
| M6 | 5.2 | bỏ E4 khi `rx_busy = 1` | D2.03 | |
| M7 | 5.2 | E5 kiểm tra pwdata thay vì giá trị sau khi gộp lane | D2.06 | |
| M8 | 6.1 | stop bit thứ hai bị bỏ | P3.2, D3.01 | |
| M9 | 6.1 | `tx_done` lên sớm 1 bit | P3.2 | |
| M10 | 6.3 | bỏ chờ `cts_n` | P3.3 | |
| M11 | 6.2 | không kiểm tra stop bit thứ hai | D4.04 | |
| M12 | 6.2 | lấy mẫu ở tick 4 thay vì tick 8 | D4.02 (δ ±2 %) | |
| M13 | 6.2 | overrun ghi đè RXDATA bằng byte mới | P5.1, D5.01 | |
| M14 | 6.4 | `rts_n` không theo `rx_dis` | P5.2, D5.02 | |
| M15 | 6.5 | soft_rst không reset IER | P6.2 | |
| M16 | 7 | `err_ie` không gồm overrun | D6.02, D5.04 | |

Mỗi mục 4.3, 4.5, 5.1, 5.2, 6.1, 6.2, 6.4, 7 có ít nhất một mutant. Mutant không test nào phát hiện chỉ ra một dòng testplan còn thiếu điểm kiểm.

### 6.4 Bộ kiểm mã hoá 108 test H (bước 8)

```bash
make regress SUITE=hidden FILES_F=files_hidden.f              # 108 test H, seed 1
make regress SUITE=all    FILES_F=files_hidden.f SEEDS="1 7"   # 128 test × 2 seed
make sim TEST=H3.07 FILES_F=files_hidden.f                     # một test
```

Ước tính điểm phần A từ `summary.csv` theo `A = Σ w_g · đạt_g / số test_g`. Ban tổ chức chấm bằng seed riêng, nên chạy nhiều seed trước khi nộp.

### 6.5 Sản phẩm nộp

| Sản phẩm | Tiêu chí chấm | Nội dung |
|---|---|---|
| Bảng yêu cầu | E4 | mục 2 của tài liệu này |
| Testplan | E4 | mục 3, ma trận truy vết mục 5 |
| Danh sách assertion | D | mục 4, có mục đặc tả trong chú thích |
| Bảng kết quả mô phỏng | E5 | mã test, seed, PASS/FAIL, đường dẫn `sim.log`, phiên bản Questa, ngày chạy |
| Báo cáo độ phủ | D1 | statement, branch, FSM state theo module; giải thích dòng chưa phủ |
| Bảng mutant | D2 | bảng mục 6.3, cột "Test phát hiện thực tế" đã điền |
| `summary.csv` bộ H | A | trên RTL cuối cùng |

---

## 7. Câu hỏi mở cho giảng viên

| # | Mục | Câu hỏi |
|---|---|---|
| Q1 | 6.2 | Xung thấp từ 0,4 tới 0,5 bit: đặc tả chỉ nói < 0,4 bit không tạo khung. Có kiểm khoảng 0,4–0,5 bit không? |
| Q2 | 6.3 | "≤ 2 chu kỳ" cho `tx_done` tính từ cuối stop bit cuối đo trên chân `tx`, hay từ tick cuối bên trong DUT? Testbench chỉ đo được qua đọc APB, nên có thêm độ trễ đọc. |
| Q3 | 6.2 | `rx_done` lên trong ≤ 1 bit sau điểm lấy mẫu stop bit cuối: điểm lấy mẫu tính theo đồng hồ bộ thu (tick 8), testbench dùng giữa stop bit danh định có được không? |
| Q4 | 6.2 | Đọc RXDATA đúng chu kỳ byte mới vừa nhận (R72) phụ thuộc thời điểm đến từng chu kỳ. Bộ ẩn có kiểm trường hợp này không? |
| Q5 | 7 | Độ trễ `irq` ≤ 2 chu kỳ tính từ sự kiện nào khi sự kiện không quan sát được ở cổng (ví dụ `tx_done` lên)? |
| Q6 | 5.2 | Ghi BAUD với `pstrb = 0000` khi div_int hiện tại hợp lệ: E5 không áp dụng vì không có lane nào được ghi. Xác nhận cách hiểu này? |
