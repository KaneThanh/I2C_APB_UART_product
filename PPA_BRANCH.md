# Branch `ppa/baud-b`: tick khi đạt hoặc vượt ngưỡng (phương án B)

## Thay đổi

Chỉ sửa `src/baud_gen.v`, đổi một phép so sánh:

```verilog
assign tick = en & ({1'b0, cnt_q} >= target);   // trước đây: ==
```

**Hành vi:**
- Khi BAUD cố định: tick giống hệt bản gốc, vì `cnt_q` không bao giờ vượt `target`.
- Chỉ khác khi BAUD được ghi trong lúc RX đang kiểm start bit (`S_START`). Lúc đó `rx_busy = 0`, nên E4 cho phép ghi. Bản gốc phải chờ counter quay vòng khoảng 4096 chu kỳ và bỏ qua các start bit mới trong lúc chờ. Bản B tick ngay chu kỳ sau.
- Cần chốt trong spec (dòng 118) xem cách xử lý này có phải là hành vi mong muốn không.

## Kết quả kiểm tra

So với `main` @ `a1fe9c5`, diện tích sau tổng hợp Yosys (corner tt, top `tt_um_hust_apb_uart`):

| Branch | Diện tích (µm²) | Thay đổi |
|---|---:|---:|
| `main` | 10 687.8 | — |
| `ppa/baud-a` | 10 497.6 | −190.2 (−1.8 %) |
| `ppa/baud-b` | **10 244.8** | **−443.0 (−4.1 %)** |
| `ppa/baud-ab` | 10 426.2 | −261.6 (−2.4 %) |

| Kiểm tra | Kết quả |
|---|---|
| Lint (Verilator) | PASS, 0 warning |
| Test APB công khai (cocotb, seed 1) | 20/20 PASS |
| Test wrapper TT (`test/`) | PASS |
| LEC RTL ↔ netlist Yosys (eqy) | PASS, 70 partition |
| STA trước layout | Giống `main`: setup WS ss 23.130 ns (đường critical là đường I/O, không qua `baud_gen`) |

**Chưa làm:** harden và số sau layout, 108 hidden test (cần Questa), GLS, test hệ thống cho trường hợp ghi BAUD trong `S_START`.

Kế hoạch gốc: `plans/rtl-ppa_recommendation.md` (trên `main`).

