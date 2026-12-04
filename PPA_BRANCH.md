# Branch `ppa/baud-ab`: kết hợp A và B

## Thay đổi

Chỉ sửa `src/baud_gen.v`. Dùng phép so sánh `>=` của B, và dùng chung bộ `+1` với counter như A:

```verilog
wire [12:0] inc = {1'b0, cnt_q} + 13'd1;
wire [12:0] lhs = carry ? {1'b0, cnt_q} : inc;
assign tick = en & (lhs >= {1'b0, div_int}) & (carry | (div_int != 12'd0));
```

**Hành vi:** giống hệt B ở mọi trạng thái (đã duyệt hết mọi tổ hợp đầu vào), nên giống bản gốc khi BAUD cố định.

**Nhận xét:** bản kết hợp nhỏ hơn A nhưng lớn hơn B, vì ABC map phép `>=` 13 bit của B gọn hơn phép so sánh có mux. Bản ghép đầu tiên dùng 2 bộ so sánh còn ra 10 689 µm², không giảm được gì. Nên chọn `ppa/baud-b` nếu chỉ lấy một branch.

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

