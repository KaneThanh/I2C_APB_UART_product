# Branch `ppa/baud-a`: dùng lại bộ cộng +1 của counter (phương án A)

## Thay đổi

Chỉ sửa `src/baud_gen.v`. Bỏ bộ cộng `target = div_int + carry - 1` và phép so sánh 13 bit. Thay bằng phép so sánh dùng chung bộ `+1` với counter:

```verilog
wire [11:0] next_cnt = cnt_q + 12'd1;
assign tick = en & (carry ? (cnt_q == div_int) : ((next_cnt == div_int) & (div_int != 12'd0)));
```

**Hành vi:** giống hệt bản gốc ở mọi trạng thái, kể cả khi BAUD đổi giữa chừng. Đã kiểm bằng cách duyệt hết mọi tổ hợp `cnt_q`, `div_int`, `carry`, và bằng testbench ngẫu nhiên so từng chu kỳ.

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

