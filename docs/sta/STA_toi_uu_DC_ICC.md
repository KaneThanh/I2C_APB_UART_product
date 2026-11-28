# Ghi chú STA, tổng hợp và layout: các lưu ý và cách tối ưu

> Tài liệu tham khảo nội bộ cho các bước STA / tổng hợp / layout của dự án APB-UART.
> Tổng hợp từ bộ tài liệu Synopsys thầy gửi (bản 2010):
>
> | Mã viết tắt | Tài liệu |
> |---|---|
> | **DC-SG** | Design Compiler 1, Student Guide 2010.12 (tập 1/2 và 2/2), Unit 1–12 |
> | **DC-LG** | Design Compiler 1, Lab Guide 2010.12 (Lab 2, 4, 5, 6, 8, 9) |
> | **DC-JA** | Design Compiler Topographical 2010.12 Job Aid (5 trang) |
> | **ICC-LG** | IC Compiler 1, Lab Guide 2010.03-SP2 (Lab 0–6) |
> | **ICC-JA** | IC Compiler 1 Job Aid (phím tắt GUI) |
>
> Ký hiệu nguồn kiểu `[DC-SG 6-44]` = Student Guide, unit 6, slide 44. Lệnh trong tài liệu là
> lệnh Synopsys (dc_shell / icc_shell). Dự án này dùng Yosys + OpenSTA + LibreLane (sky130),
> nên **mục 12** đối chiếu khái niệm sang flow mở. Nguyên lý STA và SDC dùng chung được.

---

## Mục lục

1. [Tổng quan flow và điều kiện để có kết quả tốt](#1-tổng-quan-flow-và-điều-kiện-để-có-kết-quả-tốt)
2. [Nền tảng STA](#2-nền-tảng-sta)
3. [Viết ràng buộc timing (SDC)](#3-viết-ràng-buộc-timing-sdc)
4. [Môi trường: tải, driver, PVT, mô hình dây](#4-môi-trường-tải-driver-pvt-mô-hình-dây)
5. [Nhiều clock và timing exception](#5-nhiều-clock-và-timing-exception)
6. [Kiểm tra ràng buộc và đọc báo cáo timing](#6-kiểm-tra-ràng-buộc-và-đọc-báo-cáo-timing)
7. [Tối ưu khi tổng hợp (trọng tâm)](#7-tối-ưu-khi-tổng-hợp-trọng-tâm)
8. [Floorplan trong tổng hợp và congestion](#8-floorplan-trong-tổng-hợp-và-congestion)
9. [Dữ liệu bàn giao sang layout](#9-dữ-liệu-bàn-giao-sang-layout)
10. [Layout với IC Compiler: từng bước và lưu ý](#10-layout-với-ic-compiler-từng-bước-và-lưu-ý)
11. [Bảng tra: triệu chứng → nguyên nhân → cách xử lý](#11-bảng-tra-triệu-chứng--nguyên-nhân--cách-xử-lý)
12. [Đối chiếu sang flow của dự án (Yosys / OpenSTA / LibreLane)](#12-đối-chiếu-sang-flow-của-dự-án-yosys--opensta--librelane)
13. [Checklist rút gọn](#13-checklist-rút-gọn)

---

## 1. Tổng quan flow và điều kiện để có kết quả tốt

### 1.1 Flow chuẩn (Synopsys "Galaxy")

```
RTL ──► DC Topographical (lần 1, floorplan mặc định / ước lượng)
          │  netlist lần 1
          ▼
        IC Compiler: Design Planning ──► floorplan (DEF hoặc script floorplan)
          │
          ▼
        DC Topographical (lần 2, dùng floorplan thật)   ← có thể bỏ qua nếu QoR không gắt
          │  netlist + SDC + SCANDEF (.ddc)
          ▼
        IC Compiler: data setup → place_opt → clock_opt → route_opt → chip finishing → GDSII
```

- Flow 2 lượt tổng hợp dành cho thiết kế có yêu cầu QoR khó. Nếu QoR không gắt, dùng luôn netlist lần 1 sau design planning `[DC-SG 1-13]`.
- QoR = timing, diện tích, công suất, khả năng đi dây. TTR = tổng thời gian đi hết flow `[DC-SG 1-11]`.
- So sánh kết quả DC-Topographical với **kết quả layout**, đừng so với DC dùng wire-load model, vì WLM có thể ràng buộc thừa hoặc thiếu RC dây `[DC-SG 1-20]`.

### 1.2 Bốn điều kiện để tổng hợp đạt timing gắt và tương quan tốt với layout `[DC-SG 6-5]`

1. **RTL tốt**: theo coding style của công cụ, thuật toán viết hiệu quả về mặt phần cứng sinh ra.
2. **Ràng buộc đầy đủ và chính xác**: thực tế, không over-constrain; đã khai báo mọi false path / multicycle path; mô hình dây phản ánh floorplan.
3. **Chạy chế độ Topographical** (ước lượng RC từ placement thay cho WLM) với mọi kỹ thuật tối ưu phù hợp.
4. **Compile top-down** khi bộ nhớ và thời gian cho phép.

> Không thể trông chờ công cụ "sửa" một RTL viết kém. RTL tương đương chức năng nhưng khác coding style cho kết quả khác nhau `[DC-SG 6-64]`.

---

## 2. Nền tảng STA

### 2.1 Timing path `[DC-SG 4-6]`

STA làm 3 bước: (1) chia thiết kế thành các timing path, (2) tính trễ từng path, (3) so với thời điểm yêu cầu.

| | Gồm |
|---|---|
| **Startpoint** | Cổng vào (input port); chân clock của flip-flop/register |
| **Endpoint** | Cổng ra (output port); mọi chân vào của phần tử tuần tự **trừ chân clock** (D, set, reset, enable…) |

Bốn loại path: input→reg, reg→reg, reg→output, input→output (thuần tổ hợp).

### 2.2 Unateness: mỗi path được phân tích ít nhất 2 lần `[DC-SG 7-4 notes]`

- Mỗi path được phân tích cho dữ liệu cạnh lên và cạnh xuống.
- Nếu path đi qua cổng **non-unate** (XOR, XNOR, chân Select→Out của MUX), path được phân tích **4 lần**: đầu vào còn lại lần lượt giữ 0 rồi 1.

### 2.3 Path group

- Mặc định mỗi path thuộc path group mang tên **clock capture** của nó (với output path: clock khai báo trong `set_output_delay -clock`) `[DC-SG 6-39, 6-51]`.
- Công cụ tối ưu từng group, bắt đầu từ path xấu nhất trong group. Một path chỉ thuộc một group.
- Báo cáo timing mặc định in **1 path xấu nhất cho mỗi group** (WNS; nếu group không vi phạm thì in path có slack dương nhỏ nhất).

### 2.4 Clock mặc định là "ideal" `[DC-SG 4-10, 6-87]`

Trước CTS, mạng clock coi như lý tưởng: transition 0, skew 0, insertion delay 0, không buffer, không tối ưu. DC **không** làm CTS. Vì vậy phải **mô hình hóa** skew, latency, transition ước lượng trong ràng buộc; CTS làm ở layout.

### 2.5 Công thức thời gian cho phép (single-cycle, setup)

| Path | Thời gian tối đa cho logic nội bộ | Ví dụ trong tài liệu |
|---|---|---|
| reg → reg | `T − Tsetup − Tuncertainty` | 2 − 0,2 = 1,8 ns (không uncertainty) `[DC-SG 4-8]` |
| input → reg | `T − input_delay − Tuncertainty − Tsetup` | 2 − 0,6 − 0,3 − 0,2 = 0,9 ns `[DC-SG 4-18]` |
| reg → output | `T − Tuncertainty − output_delay` | 2 − 0,3 − 0,8 = 0,9 ns `[DC-SG 4-21]` |
| input → output | `T − Tunc − input_delay − output_delay` | 2 − 0,3 − 0,4 − 0,3 = 1,0 ns `[DC-SG 4-26]` |

- `set_input_delay` = thời điểm muộn nhất dữ liệu tới cổng, tính **sau** cạnh launch của mạch ngoài.
- `set_output_delay` = thời gian mạch ngoài cần (trễ logic ngoài + setup), tính **trước** cạnh capture.
- Nguyên tắc: *mình khai báo phần thời gian mạch ngoài đã dùng, công cụ tính phần còn lại cho logic bên trong* `[DC-SG 4-34]`.

### 2.6 Cấu trúc báo cáo timing `[DC-SG 7-5…7-8]`

1. **Path information**: startpoint, endpoint, path group, path type (max/min), operating condition, chế độ WLM.
2. **Data arrival**: `clock network delay` + `input external delay` + trễ từng cell/net (cột Incr) → `data arrival time`.
3. **Data required**: cạnh clock capture + clock network delay − uncertainty − library setup → `data required time`.
4. **Slack** = required − arrival (dương = MET, âm = VIOLATED).

- Uncertainty và output delay hiện với **dấu âm** vì chúng bị trừ khỏi required time `[DC-LG Lab 8]`.
- Số Incr ở chân ra của cell = trễ cell + trễ net ở chân vào. Muốn tách trễ net riêng, dùng `-input_pins` `[DC-SG 7-5 notes]`.
- Incr tại chính input port là thời gian để tín hiệu có transition đó đạt tới ngưỡng chuyển mạch (do `set_driving_cell`), không phải trễ dây `[DC-LG Lab 8]`.

---

## 3. Viết ràng buộc timing (SDC)

### 3.1 Clock

```tcl
reset_design                                   ;# chỉ 1 lần, đầu file ràng buộc
create_clock -period 2 -name MCLK [get_ports clk]
set_clock_uncertainty -setup 0.14 [get_clocks MCLK]
set_clock_latency -source -max 0.3 [get_clocks MCLK]   ;# gốc clock → port
set_clock_latency        -max 0.12 [get_clocks MCLK]   ;# port → chân clock FF (trước CTS)
set_clock_transition     -max 0.08 [get_clocks MCLK]
```

Lưu ý:

- **Đơn vị thời gian lấy từ thư viện** (thường 1 ns nhưng có thể 10 ps, 1 ps…). Kiểm tra bằng `report_lib` hoặc thuộc tính `time_unit_name` `[DC-SG 4-7 notes]`.
- Mặc định clock lên ở 0, duty 50 %, tên clock = tên port nếu không có `-name`.
- **Không dùng `-waveform` để tạo offset**. Trong môi trường nhiều clock, offset bằng waveform có thể khiến công cụ chọn sai cạnh launch/capture. `-waveform` chỉ để đổi duty cycle hoặc đảo pha. Muốn offset thì dùng `set_clock_latency -rise/-fall` `[DC-SG 8-8 notes]`.
- Duty cycle chỉ quan trọng khi có FF chạy cả cạnh lên và cạnh xuống.
- `set_clock_uncertainty` không có `-setup/-hold` sẽ gán **cùng giá trị cho cả setup lẫn hold**. Nên tách để thêm margin cho setup mà không phạt hold `[DC-SG 4-12 notes]`.
- Uncertainty giữa hai miền clock: `set_clock_uncertainty -setup X -from CLK1 -to CLK2`.

**Uncertainty trước và sau CTS** `[DC-SG 4-16]`:

| | Trước CTS (tổng hợp) | Sau CTS (STA/opt) |
|---|---|---|
| Uncertainty | skew + jitter + margin (vd 0,3 + 0,05 + 0,15 = 0,5) | **chỉ jitter + margin** (vd 0,2) |
| Network latency | `set_clock_latency` ước lượng | thay bằng `set_propagated_clock` |
| Transition | `set_clock_transition` | bỏ, dùng giá trị tính thật |
| Source latency | giữ | giữ |

### 3.2 Clock sinh ra (generated clock) `[DC-SG 9-11…9-13]`

- `create_clock` **không lan qua phần tử tuần tự**. Clock chia tần từ FF phải khai báo `create_generated_clock`.

```tcl
create_generated_clock -name CLK_SLW -divide_by 2 \
    -source [get_ports CLK] [get_pins DIV_CLK_reg/Q]
```

- FF viết trong RTL (chưa tổng hợp) vẫn dùng được tên GTECH: cell `TEN_TIN_HIEU_reg`, chân `Q`, `QN`, `clocked_on` (clock), `next_state` (D), `clear`, `preset` `[DC-SG 9-13 notes]`.
- **Latency ideal của generated clock mặc định = 0**, không thừa kế từ master. Phải tự khai báo: source latency ≈ source latency master + trễ CLK→FF1/Q; network latency ≈ trễ FF1/Q → chân clock đích. Sau CTS, các giá trị ideal này bị bỏ qua và tính thật.
- Ưu tiên generated clock thay vì `create_clock` trên chân Q, vì `create_clock` sẽ bỏ qua trễ thật tới FF1/Q khi propagated `[DC-SG 9-12 notes]`.

### 3.3 Virtual clock `[DC-SG 4-28, 4-29]`

Clock không nối vào port/pin nào, chỉ làm tham chiếu cho input/output delay. Dùng cho:

- Thiết kế thuần tổ hợp (không có port clock).
- Tách ràng buộc cho path tổ hợp input→output chạy song song với path tuần tự (xem `[DC-LG Lab 9]`, mục 5.2).
- Mô hình latency của mạch ngoài khác latency của mình.

```tcl
create_clock -name VCLK -period 2     ;# bắt buộc có -name, không có port
```

### 3.4 Input / output delay

```tcl
set all_in_ex_clk [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  -max 0.6 -clock MCLK $all_in_ex_clk
set_output_delay -max 0.8 -clock MCLK [all_outputs]
```

- Loại port clock khỏi `all_inputs` (hoặc `remove_input_delay [get_ports clk]`). Với `group_path` thì không cần, vì port clock không phải startpoint `[DC-SG 6-43 notes]`.
- **Cạnh xuống** của mạch ngoài: thêm `-clock_fall`.
- **Nhiều path ngoài vào/ra cùng port**: lệnh thứ hai phải có `-add_delay`, nếu không sẽ **ghi đè** lệnh đầu. Công cụ ràng buộc logic bên trong theo path chặt hơn `[DC-SG 8-14…8-20]`.
- Thứ tự option trong lệnh Tcl không quan trọng, nhưng **đối tượng (port/pin) phải ở cuối** `[DC-SG 8-24]`.
- **I/O mặc định thừa kế latency và uncertainty của clock** khai báo bằng `set_clock_latency/uncertainty` `[DC-SG 4-23, 8-21]`.
- Khi latency của mạch ngoài khác của mình `[DC-SG 8-22, 8-23]`:

```tcl
# Jane (mạch phát) có source latency 0.18 thay vì 0.30
set_input_delay  -max [expr 0.6 + 0.18] -clock Clk -source_latency_included  [all_inputs]
# Joe (mạch thu) có network latency 0.07 thay vì 0.12
set_output_delay -max [expr 0.8 - 0.07] -clock Clk -network_latency_included [all_outputs]
```

  Output delay lớn hơn nghĩa là dữ liệu phải tới **sớm hơn**. Muốn mô hình dữ liệu được phép tới muộn hơn thì **giảm** output delay.

### 3.5 Khi chưa biết số liệu I/O: time budgeting `[DC-SG 4-30…4-33]`

- **Thà budget bảo thủ còn hơn để path không ràng buộc.**
- Ví dụ budget kinh điển: cho logic vào/ra dùng 40 % chu kỳ → mỗi bên còn 20 % margin (gồm clk→Q và setup).

```tcl
create_clock -period 10 [get_ports CLK]
set_input_delay  -max 6 -clock CLK [all_inputs]     ;# logic vào được 4 ns = 40 %
remove_input_delay [get_ports CLK]
set_output_delay -max 6 -clock CLK [all_outputs]
```

- Nếu mọi block đều **register ở đầu ra**, budget rất dễ:

```tcl
set clk_to_q_max 1.5 ;# FF chậm nhất lái vào input của mình
set clk_to_q_min 0.9 ;# FF nhanh nhất ở đầu ra của mình
set_input_delay  -max $clk_to_q_max -clock CLK $all_in_ex_clk
set_output_delay -max [expr 10 - $clk_to_q_min] -clock CLK [all_outputs]
```

### 3.6 Ràng buộc diện tích `[DC-SG 4-35, 4-53]`

- `compile_ultra` tự đặt max_area = 0 và **bỏ qua** `set_max_area` của người dùng. Diện tích luôn **ưu tiên thấp nhất**, không bao giờ làm hỏng timing.
- Với `compile` thường: không đặt area constraint thì chỉ tối ưu diện tích tối thiểu. Đặt 0 thì tối ưu tới lúc lợi ích giảm dần (tốn thời gian chạy hơn). Đơn vị diện tích do nhà cung cấp thư viện quy định, phải hỏi.

### 3.7 Thói quen viết file ràng buộc `[DC-SG 4-39…4-42]`

- Mở đầu bằng `reset_design`, và chỉ **một** `reset_design` dù có nhiều file ràng buộc.
- Comment cùng dòng lệnh phải có dấu `;` trước `#`.
- Không viết tắt lệnh/option, không dùng alias trong script; tránh "snake script" (script gọi script gọi script).
- Không `source` script từ file setup khởi động (trừ script chỉ định nghĩa `proc`).
- Kiểm tra cú pháp trước khi chạy: `dcprocheck TOP.con`.
- Trong Tcl, `{}` là "hard quote": `set_app_var link_library {* $target_library}` sẽ **không** thay biến. Dùng `"..."`.
- Dùng `set_app_var` thay `set` cho biến của công cụ: viết sai tên biến thì `set_app_var` báo lỗi, còn `set` lặng lẽ tạo biến mới `[DC-SG 2-26]`.
- Phép chia số nguyên: `[expr 1000/75]` = 13. Muốn số thực phải có toán hạng thực: `[expr 1000/75.0]` `[DC-SG 9-8 notes]`.

---

## 4. Môi trường: tải, driver, PVT, mô hình dây

Mặc định công cụ giả định **tải 0, transition 0 ở I/O, RC dây = 0, không scale PVT**: môi trường cực kỳ lạc quan `[DC-SG 5-4 notes]`. Trễ cell phụ thuộc transition vào, tải ra và PVT.

### 4.1 Tải ở output

```tcl
set_load [expr 30.0/1000] [get_ports B]                          ;# 30 fF, đơn vị thư viện pF
set_load [load_of my_lib/AN2/A] [get_ports B]                    ;# bằng 1 chân vào AN2
set_load [expr {[load_of my_lib/inv1a0/A]} * 3] [get_ports B]    ;# 3 inverter
```

- **Chỉ rõ loại đối tượng**: `set_load 5 SUM` mơ hồ nếu port và net cùng tên. Đặt lên **net** thì **thay** C dây tính toán; đặt lên **port** thì **cộng thêm** vào C dây `[DC-SG 3-7 notes]`.

### 4.2 Transition / driver ở input

```tcl
set_input_transition 0.12 [get_ports A]                  ;# cấp chip, biết số cụ thể
set_driving_cell -lib_cell FD1 -pin Qn [get_ports A]     ;# cấp block, biết cell lái
```

- Không ghi `-pin` thì dùng **chân ra đầu tiên** trong định nghĩa cell.
- `set_driving_cell` còn **áp luôn max_capacitance của cell lái** lên port. Công cụ lấy luật chặt hơn, nên `set_max_capacitance` của mình có thể bị lờ đi. Dùng `-no_design_rule` để tránh `[DC-SG 5-15 notes]`.
- Transition tại input bắt đầu **sau** thời điểm `set_input_delay`, nên có thêm một khoản trễ cộng dồn `[DC-SG 8-16]`.
- **Khuyến nghị chính xác** `[DC-SG 8-17]`: số `set_input_delay` nên là trễ của mạch ngoài **ở tải 0**, và `set_driving_cell` trùng driver thật của mạch ngoài. Nếu không, ràng buộc sẽ có sẵn độ bi quan.
- Tải phụ trên input (input còn nối ra block khác): `set_load` lên input port làm chậm transition, nhưng chỉ khi dùng `set_driving_cell`. Với `set_input_transition` thì `set_load` không ảnh hưởng transition `[DC-SG 8-25]`.

### 4.3 Load budgeting khi chưa biết driver và tải `[DC-SG 5-12…5-15]`

1. Giả định cell **yếu** lái tất cả input.
2. Giới hạn điện dung vào của mỗi input port.
3. Ước lượng số block mà mỗi output có thể phải lái.

```tcl
set_driving_cell -no_design_rule -lib_cell inv1a1 $all_in_ex_clk
set MAX_INPUT_LOAD [expr [load_of ssc_core_slow/and2a1/A] * 10]
set_max_capacitance $MAX_INPUT_LOAD $all_in_ex_clk
set_load [expr $MAX_INPUT_LOAD * 3] [all_outputs]
```

Cách khác không tùy tiện: lấy `max_capacitance` lớn nhất trong thư viện làm tải output bảo thủ (script ở `[DC-JA trang 2]`, `[DC-SG 5-20]`).

> Không over-constrain luật DRC do người dùng đặt: DRC mặc định **ưu tiên cao hơn timing và area** `[DC-SG 5-15 notes]`.

### 4.4 PVT / operating condition `[DC-SG 5-16…5-18]`

- Mỗi thư viện .db đặc trưng ở một bộ PVT "nominal" (khác "typical"). Thư viện có thể chứa thêm operating condition để derate.
- `list_libs`, `report_lib <lib>`, rồi `set_operating_conditions -max <tên>`.
- Không chỉ định thì dùng `default_operating_conditions` của thư viện (nếu có).

### 4.5 Wire-load model và Topographical `[DC-SG 5-24…5-31]`

- WLM: một R, một C cho mỗi net theo fanout, là trung bình thống kê, không đặc thù cho thiết kế. Hỏi nhà cung cấp chọn model theo kích thước.
- Chế độ: `top` (mặc định, cho layout phẳng), `enclosed` (WLM nhỏ nhất bao trọn net, cho layout phân cấp), `segmented` (**không khuyến nghị**, lạc quan).
- Với công nghệ UDSM, WLM không đủ. Topographical bỏ WLM, ước lượng chiều dài dây bằng placement nên tương quan với layout tốt hơn nhiều.

---

## 5. Nhiều clock và timing exception

### 5.1 Clock đồng bộ nhiều tần số `[DC-SG 9-5…9-9]`

- Công cụ xét các cạnh trong chu kỳ chung (LCM) để tìm cặp launch/capture xấu nhất. Kiểm tra bằng `report_interclock_relation`.
- Output nối tới 2 mạch thu khác clock: dùng `-add_delay`, logic bị ràng buộc theo giá trị nhỏ hơn.

### 5.2 Clock loại trừ nhau và bất đồng bộ

| Quan hệ | Lệnh | Ý nghĩa trong DC/PT | Ý nghĩa với crosstalk (PT-SI) |
|---|---|---|---|
| Logically exclusive | `set_clock_groups -logically_exclusive -group A -group B` | Không phân tích path giữa A và B | Vẫn coi hai clock có thể cùng tồn tại → delta delay **bi quan** |
| Physically exclusive | `set_clock_groups -physically_exclusive …` | Như trên | Không có tương tác crosstalk → **chính xác** khi hai clock không bao giờ cùng có mặt |
| Asynchronous | `set_clock_groups -asynchronous …` | Không phân tích path | Cửa sổ chồng lấn "vô hạn" → worst case thực tế. Dùng false path thay thế sẽ **lạc quan** |

`[DC-SG 9-14…9-30 notes]`

- `set_clock_groups` gọn hơn nhiều `set_false_path` (1 lệnh 4 clock = 8 false path).
- **Cẩn thận "loại trừ một phần"**: nếu chỉ một số path loại trừ, dùng false path có `-through`, đừng khai báo cả cặp clock là exclusive vì sẽ tắt luôn path hợp lệ `[DC-SG 9-17, 9-18]`.
- Nhiều clock qua MUX vào cùng FF: mặc định mỗi register chỉ được gán **một** clock, chọn ngẫu nhiên, không xét worst case. Bật `set_app_var timing_enable_multiple_clocks_per_reg true` rồi khai báo clock group `[DC-SG 9-19, 9-20]`.
- Chỉ các FF sau MUX loại trừ nhau (FF khác thì không): tạo **generated clock tại chân ra MUX** (`-divide_by 1`, cái thứ hai có `-add`), khai báo hai generated clock là `-physically_exclusive` `[DC-SG 9-26]`.
- Không nên tạo generated clock trên chân của sub-block phân cấp (gây cảnh báo UITE-130/136 ở PT/ICC). Lấy chân ra của cell lái thật `[DC-SG 9-26 notes]`:

```tcl
proc get_driving_pin {pin} {
  return [get_pins -leaf -of [all_connected [get_pins $pin]] -filter {pin_direction =~ *out}]
}
create_generated_clock -divide_by 1 -name MCLK1 -source CLK1 [get_driving_pin I_MUX_CLK/MCLK]
```

- `set_case_analysis` giới hạn tối ưu theo **một** chế độ; người dùng phải tự chọn đúng chế độ xấu nhất. Clock group / false path để công cụ tự tìm worst case cho từng path `[DC-SG 9-16 notes]`.
- Với clock bất đồng bộ, **người thiết kế chịu trách nhiệm chống metastability** (FF đồng bộ 2 tầng, FIFO 2 cổng…). Ràng buộc chỉ để tắt tối ưu path giữa các miền, tránh lãng phí thời gian chạy và tránh bỏ quên path thật sự quan trọng `[DC-SG 9-29]`.

### 5.3 Path song song tổ hợp + tuần tự `[DC-LG Lab 9]`

Ví dụ: input vừa đi qua logic tổ hợp ra output, vừa vào FF. Ràng buộc I/O cho path tuần tự (5 ns, in 2 ns, out 4 ns) làm path tổ hợp chỉ còn −1 ns, không thể đạt. Cách xử lý:

```tcl
create_clock -name vclk -period 6                          ;# path tổ hợp được 6 ns
set in_ports [get_ports "coeff* adr_i*"]
set_input_delay  0 -clock vclk -add_delay $in_ports
set_output_delay 0 -clock vclk -add_delay [all_outputs]
set_clock_groups -name g1 -logically_exclusive -group clk -group vclk
set_false_path -from [get_clocks clk] -through $in_ports -through [all_outputs] -to [get_clocks clk]
```

### 5.4 Multicycle path `[DC-SG 9-31…9-37]`

- Công cụ không phân tích logic enable, nên path chỉ được bắt mỗi N chu kỳ vẫn bị ràng buộc 1 chu kỳ.
- Setup multiplier mặc định 1; hold multiplier mặc định 0, nghĩa là kiểm tra hold ở cạnh **ngay trước** cạnh kiểm tra setup.
- Chỉ dời setup sang cạnh N thì hold cũng bị dời theo, thành gần như không thể tổng hợp (setup 60 ns và hold 50 ns). **Quy tắc: hold = setup − 1** để đưa hold về cạnh gốc:

```tcl
set_multicycle_path -setup 6 -from {A_reg[*] B_reg[*]} -to C_reg[*]
set_multicycle_path -hold  5 -from {A_reg[*] B_reg[*]} -to C_reg[*]
```

- Áp trước compile, dùng tên cell register (công cụ tự tìm chân). Nếu mơ hồ thì dùng `XYZ_reg/clocked_on` hoặc `XYZ_reg/next_state`.
- Khi block bị auto-ungroup, exception tự được "đẩy xuống" phần tử bên trong `[DC-SG 9-36 notes]`.
- **Không có cảnh báo khi exception không hợp lệ.** Luôn chạy `report_timing_requirements -ignored`; sửa bằng `reset_path -from …` `[DC-SG 9-37]`.

---

## 6. Kiểm tra ràng buộc và đọc báo cáo timing

### 6.1 Trình tự kiểm tra trước khi compile `[DC-SG 2-30, 2-31, 4-43…4-46]`

```tcl
read_verilog {A.v B.v TOP.v}
current_design TOP              ;# đặt tường minh, đừng nhớ quy tắc "file nào đọc sau"
if {[link] == 0}         { echo "Linking Error";      exit }
if {[check_design] == 0} { echo "Check Design Error"; exit }
redirect -tee -file precompile.rpt {source -echo -verbose TOP.con}
redirect -append -tee -file precompile.rpt {report_port -verbose}
redirect -append -tee -file precompile.rpt {report_clock}
redirect -append -tee -file precompile.rpt {report_clock -skew}
redirect -append -tee -file precompile.rpt {check_timing}
```

- **Luôn `link` tường minh ngay sau khi đọc**: lỗi link khi auto-link chỉ là *warning*, lệnh vẫn chạy, có thể tổng hợp mất hàng giờ trên thiết kế thiếu module `[DC-SG 2-11 notes]`.
- Trong batch mode, lỗi không làm dừng script. Dùng giá trị trả về 1/0 của `link`/`check_design` để chặn.
- `check_timing` cảnh báo: endpoint thiếu ràng buộc, clock thiếu/chồng/nhiều clock, tín hiệu clock-gating, …
- `report_port -verbose` để thấy cổng thiếu input/output delay.
- Lưu ddc **chưa map** sau link để lần sau đọc nhanh (`write -f ddc -hier -out unmapped/TOP.ddc`).
- `elaborate` là cách duy nhất đổi parameter khi đọc thiết kế (`elaborate TOP -parameters "N=8"`).

### 6.2 Sau compile: đọc theo thứ tự

1. `report_constraint -all_violators` (alias `rc`): **báo cáo đầu tiên** sau mỗi lần compile. Không có vi phạm thì không cần phân tích thêm `[DC-SG 6-53]`.
2. `report_timing` với option phù hợp để đào sâu path vi phạm.
3. `report_qor`, `report_area`, `report_path_group`.

### 6.3 Option `report_timing` hay dùng `[DC-SG 7-9, 7-10 notes]`

| Option | Tác dụng |
|---|---|
| `-delay max \| min` | setup (mặc định) / hold |
| `-from / -to / -through` | chọn path; nhiều `-through` liên tiếp = AND, danh sách trong một `-through` = OR |
| `-group <tên>` | path xấu nhất của group đó |
| `-max_paths N` | N path xấu nhất, **mỗi endpoint 1 path** |
| `-nworst M` | cho phép tới M path mỗi endpoint |
| `-input_pins` | tách trễ net (từ chân ra cell trước tới chân vào cell sau) |
| `-nets` | tên net + fanout (không có trễ) |
| `-capacitance`, `-transition_time` | C, slew |
| `-significant_digits N` | số chữ số |

### 6.4 Cách chẩn đoán mẫu `[DC-SG 7-11…7-13]`

Tình huống: WNS = −1,46 ns trên chu kỳ 5,52 ns (>26 %), endpoint `coeff_reg`; còn nhiều vi phạm nhỏ (<6 %) ở `mul_reg`.

1. WNS quá lớn → nghi **input bị over-constrain** (input delay 3 ns = 60 % chu kỳ).
2. `mul_reg` là reg→reg nhưng cùng group với path input xấu nhất, nên **bị bỏ qua khi tối ưu**.
3. Kiểm tra critical range hiện tại: `report_path_group`.
4. Tách group cho input, đặt critical range + weight cho group clock, compile incremental:

```tcl
group_path -name INPUTS_COEFF -to coeff_reg*/D
group_path -name clk -critical_range 0.33 -weight 5
compile_ultra -scan -timing -retime -incremental
```

### 6.5 Sanity check "zero interconnect" (ICC) `[ICC-LG Lab 1]`

```tcl
set_zero_interconnect_delay_mode true
report_timing
set_zero_interconnect_delay_mode false
```

Với C dây = 0, slack phải dương hoặc chỉ vi phạm rất nhỏ (~1 % yêu cầu). Nếu vi phạm lớn ngay khi chưa có dây thì netlist/ràng buộc có vấn đề, đừng mang đi layout.

---

## 7. Tối ưu khi tổng hợp (trọng tâm)

### 7.1 Thứ tự ưu tiên của bộ tối ưu `[DC-SG 6-113]`

```
DRC (max_transition / max_capacitance / max_fanout)  >  Timing  >  Power  >  Area
```

- DRC đến từ thư viện (và người dùng). Sửa DRC = chèn/bỏ buffer, đổi kích thước cell, có thể làm chậm path critical.
- Đảo ưu tiên: `set_cost_priority -delay` hoặc `compile_ultra -timing`. Vẫn sửa DRC nhưng không hy sinh delay; DRC còn lại xử lý ở layout `[DC-SG 6-85, 6-86]`.
- Ý nghĩa các luật DRC `[DC-SG 6-85 notes]`: max_cap giữ tải trong vùng đặc trưng hóa của mô hình timing và giảm electromigration; max_transition gián tiếp giảm công suất ngắn mạch (khi đầu vào ở 0,2–0,8 VDD cả PMOS và NMOS cùng dẫn); max_fanout do nhà cung cấp tự định nghĩa. **Không tự sửa các luật này nếu không hiểu rõ hệ quả.**

### 7.2 RTL viết sao cho công cụ tối ưu được `[DC-SG 6-64…6-71]`

| Nên | Không nên | Lý do |
|---|---|---|
| Đặt các phép toán **bên trong cùng một `if`/`case`** để công cụ tự quyết resource sharing | Tính `Op1 = A+B; Op2 = C+D` ở ngoài rồi `if` chọn | Ngoài `if` thì không share được, diện tích lớn không cần thiết |
| Để công cụ quyết có share hay không | "Ép" share bằng MUX đầu vào rồi 1 bộ cộng (`SUM = Op1 + Op2` với Op1/Op2 chọn theo SEL) | Ép share **không gỡ được**; xấu nếu SEL→SUM là path critical |
| Viết biểu thức số học không ngoặc thừa | Dùng ngoặc ép thứ tự phép toán | Ngoặc ngăn **operator reordering** đưa tín hiệu đến muộn về gần đầu ra |
| Suy nghĩ phần cứng mà vòng `for` sinh ra | Đặt phép cộng trong `for` | `for` được **unroll**; logic nhân bản không bị tối ưu bỏ đi, chỉ được làm nhanh/nhỏ |

Ví dụ thuật toán ưu tiên ngắt `[DC-SG 6-70, 6-71]`: cộng OFFSET **trong** vòng lặp 8 lần sinh ra 8 bộ cộng nối chuỗi + cờ DONE. Viết lại: duyệt từ MSB về LSB (lợi dụng thứ tự ưu tiên của `if`), chỉ chọn `TEMP_OFFSET` trong vòng lặp, **cộng một lần ngoài vòng lặp**. Bớt 7 bộ cộng và logic DONE, vừa nhỏ vừa nhanh.

> Ghi chú: compile_ultra có thể share bộ cộng mà không cần viết lại code (DC Expert thì cần) `[DC-SG 6-66 notes]`. Ngoặc chỉ ảnh hưởng ở bước đọc RTL (Presto) `[DC-SG 6-69 notes]`.

**Pipeline** `[DC-SG 6-30…6-33]`:

- Đặt mỗi pipeline vào **sub-block riêng** để áp register retiming có chọn lọc.
- Gom register ở **đầu vào hoặc đầu ra** khối pipeline (FF/latch D đơn giản ở đầu ra; register có set/reset ở đầu vào) để mọi thuật toán datapath được áp dụng.
- Có thể dùng `DW_pl_reg`. Nếu RTL không viết được như vậy, dùng adaptive retiming thay register retiming.

**Phân hoạch (partitioning)** `[DC-SG 6-77…6-84]`:

- Sub-design "phân hoạch kém" = data input không lấy trực tiếp từ output của register, hoặc data output không được register. Ranh giới phân cấp cắt ngang logic tổ hợp sẽ chặn tối ưu.
- Tránh **glue logic ở top**; gom glue logic vào block cạnh nó (`group` rồi `ungroup -start_level 2`).
- Block cỡ lớn và cân bằng giúp công cụ hiệu quả nhất; block có output đã register thì dễ suy ra ràng buộc.

```tcl
set GLUE_CELLS [get_cells * -filter "is_hierarchical == false"]
group -design ALU_NEW -cell_name I_ALU_NEW "$GLUE_CELLS I_ALU"
ungroup -start_level 2 I_ALU_NEW
```

### 7.3 Tối ưu mặc định của `compile_ultra` `[DC-SG 6-6…6-13]`

- **3 mức**: kiến trúc (high-level synthesis: resource sharing, implementation selection, operator reordering, chia sẻ biểu thức con chung) → logic (GTECH, structuring) → cổng (mapping, DRC fixing).
- **High map effort + Critical Path Resynthesis (CPR)**: cone logic chứa path vi phạm cứng đầu được đưa về mức logic rồi map lại, lặp nhiều lần.
- **DesignWare datapath generator**: mỗi toán tử `+ - * < > <= >=` chọn kiến trúc **nhỏ nhất mà vẫn đạt timing** (ripple, carry-select, Kogge-Stone, Sklansky, …). Toán tử >4 bit suy ra sub-block phân cấp.
- **Biến đổi CSA** (carry-save adder): cây CSA nhỏ như ripple nhưng chỉ ~1 trễ full-adder mỗi tầng; nhân và cộng/trừ gộp thành cây CSA; trừ chuyển thành cộng bù 2 (các số "+1" nối vào Cin, không tốn diện tích).
- **Tối ưu biểu thức số học**: gộp hằng (`A+2*B-2+B-A+7 → 3*B+5`), chia sẻ biểu thức con, SOP→POS, dùng chung bộ trừ cho các phép so sánh, nhân hằng song song bằng dịch + cộng.
- **Load splitting / logic duplication** cho net fanout lớn trên path critical (nhanh hơn, lớn hơn). Nhân bản logic tổ hợp luôn bật; **register không nhân bản mặc định** (`set_register_replication`).
- **ALIB**: cache các cách hiện thực hàm Boolean phức tạp theo thư viện, tạo một lần ở compile_ultra đầu tiên (có thể chạy trước bằng `alib_analyze_libs` để tiết kiệm thời gian). ALIB **không** tạo lại khi thêm/bỏ `dont_use`.

### 7.4 Các tối ưu người dùng điều khiển `[DC-SG 6-15…6-49]`

#### a) Boundary optimization (mặc định BẬT với compile_ultra)

- Lan truyền hằng, chân không nối, thông tin đảo pha qua ranh giới block → giảm trễ và diện tích.
- **Có thể đổi tên/xóa/đảo chân block** (đuôi `_BAR`), làm hỏng testbench RTL đang probe/drive chân nội bộ, gây khó cho công cụ formal bên thứ ba.
- Tắt chọn lọc: `set_boundary_optimization <block> false`; tắt hết: `compile_ultra -no_boundary`.
- Mọi biến đổi được ghi vào file SVF (mặc định `default.svf`) cho Formality. Đặt `set_svf <tên>.svf` **trước khi đọc RTL**.

#### b) Auto-ungrouping (mặc định BẬT)

- Gỡ phân cấp của sub-design phân hoạch kém **có path I/O vi phạm timing**, và của DesignWare.
- Giữ phân cấp (phục vụ verification, hoặc block pipeline cần retiming): `set_ungroup <block> false`. Giữ DesignWare: `set_app_var compile_ultra_ungroup_dw false`. Tắt hết: `-no_autoungroup`.
- Sau ungroup, tên cell giữ đường dẫn cũ (dấu `/` thành ký tự trong tên) nên vẫn truy được nguồn gốc `[DC-LG Lab 6]`.
- Block có `dont_touch` thì không compile và không ungroup.

#### c) Test-ready synthesis: `-scan`

- Thay FF bằng scan FF ngay khi compile (chưa nối chuỗi) để mô hình đúng diện tích, setup lớn hơn và tải fanout thêm của scan chain từ đầu.
- **Đã dùng `-scan` ở compile đầu thì mọi compile incremental sau cũng phải có `-scan`**, nếu không scan FF có thể bị đổi ngược lại thành FF thường.
- Shift register tự nhận diện, chỉ FF đầu thay bằng scan FF (tiết kiệm diện tích và fanout scan-enable). Tắt: `set compile_seqmap_identify_shift_registers false`.

#### d) `-timing`: tối ưu tập trung QoR timing

- Chạy thêm thuật toán và vòng lặp tối ưu delay, đặt delay **ưu tiên hơn DRC**. Tốn thời gian chạy hơn.
- **Chỉ dùng cho thiết kế timing-critical.** Không critical thì bỏ, công cụ tự bật tối ưu diện tích high effort.

#### e) Adaptive retiming: `-retime`

- Di chuyển register **cục bộ** quanh path critical để giảm WNS; không cân bằng toàn cục, gần như không tốn thời gian. Có thể tạo thêm vi phạm nhỏ để đổi lấy WNS tốt hơn (ví dụ WNS −0,12 → −0,04 nhưng xuất hiện một vi phạm −0,01) `[DC-SG 6-24 notes]`.
- Register bị dời đổi tên `R_##`, được ghi vào SVF.
- Chặn: `set_dont_retime <cell|design> true` (ví dụ register vị trí cố định, register output bắt buộc).

#### f) Register (pipeline) retiming: `set_optimize_registers true -design <Pipeline>`

- Cho khối **pipeline thuần**. Di chuyển, tách, gộp register qua cone logic, giữ nguyên chức năng end-to-end và số tầng.
- Các pha: tối ưu datapath → **min-period retiming** (cân bằng slack giữa các tầng) → **min-area retiming** (dùng slack dương giảm số register) → tối ưu logic → adaptive retiming hậu xử lý (luôn chạy, không phụ thuộc `-retime`).
- Register sau retiming đổi tên `clockname_r_REG#_S#` (`S#` = số tầng). Kiểm tra: `get_cells -hier *r_REG*_S*`.
- Giữ output pipeline là register: `set_dont_retime [get_cells U_Pipeline/P3_reg*] true`.
- Auto-ungroup tự tắt với design có `set_optimize_registers true`.
- Adaptive và register retiming **dùng song song được** trong một lần compile.

#### g) Path group tự định nghĩa: critical range và weight

Vấn đề `[DC-SG 6-40, 6-41]`:

1. Trong một group, tối ưu dừng khi path xấu nhất không cải thiện được nữa, nên **path gần critical không được tối ưu**.
2. Nếu path critical là path I/O bị ràng buộc bi quan và công cụ "bỏ cuộc" ở đó, **toàn bộ path reg→reg (ràng buộc chính xác) bị bỏ qua**.

Giải pháp:

```tcl
group_path -name INPUTS  -from [all_inputs]
group_path -name OUTPUTS -to   [all_outputs]
group_path -name COMBO   -from [all_inputs] -to [all_outputs]
group_path -name CLK -critical_range 0.2 -weight 5     ;# reg→reg
```

- Mỗi group tối ưu độc lập; path xấu nhất của group này không chặn group khác.
- Path tổ hợp khớp cả `-from` lẫn `-to` vào COMBO; `-from` ưu tiên hơn `-to`; kết quả không phụ thuộc thứ tự lệnh `[DC-SG 6-43 notes]`.
- **Critical range**: tối ưu cả các path trong khoảng X ns tính từ path xấu nhất. Giảm được **TNS** dù không giảm được WNS; không bao giờ cải thiện path phụ nếu làm xấu path critical. Khuyến nghị **≤ 10 % chu kỳ** (vượt thì thời gian chạy tăng mạnh).
- **Weight**: cost = slack âm × weight. Khuyến nghị **5** cho path quan trọng nhất (reg→reg), **2** cho ít quan trọng hơn, **1** (mặc định) cho path I/O ước lượng. **Đừng dùng weight 100**: có thể đổi 10 ps cải thiện reg→reg lấy 1000 ps xấu thêm ở input `[DC-SG 6-45 notes]`.
- Weight có thể làm **xấu thêm** path tệ nhất của group khác nếu tổng cost giảm (ví dụ đổi FF có clk→Q nhanh hơn nhưng setup lớn hơn) `[DC-SG 6-46 notes]`.
- Weight không làm công cụ tối ưu path vốn bị bỏ qua; chỉ critical range hoặc tách group mới làm được việc đó `[DC-SG 6-51 notes]`.
- Nhiều clock: mỗi clock một group, critical range = 10 % chu kỳ **của clock đó** `[DC-SG 6-47]`.

**Khuyến nghị dùng group_path** `[DC-SG 6-59 notes]`:

- *Trước compile đầu*: I/O ước lượng → tách INPUTS/OUTPUTS/COMBO khỏi reg→reg; reg→reg: critical range 10 %, weight 5 (2 cho ít critical); I/O không đặt gì. Path biết trước là quan trọng → group riêng, critical range 0,1 × max delay, weight 2–5.
- *Trước incremental*: nếu thấy path "quan trọng" vi phạm trong khi path ít quan trọng cùng group đã đạt → tách group, critical range 10 %, weight 5.

#### h) Multi-core

- `set_host_options -max_cores N`. Đây là số core **yêu cầu**, không phải tối đa. **Không bao giờ đặt nhiều hơn số core thật** (thời gian chạy tăng vọt). Tăng tốc tốt nhất ở 4 core, 4→16 lợi ít hơn 1→4. Mỗi license cho 2 core. Đo bằng wall-clock, không phải CPU time.

#### i) Một số điều khiển khác

| Mục đích | Lệnh |
|---|---|
| Cách ly path nội bộ khỏi tải ngoài chưa chắc chắn | `set_isolate_ports -type inverter [all_outputs]` (cặp inverter thường cho timing tốt hơn buffer) `[DC-SG 8-31]` |
| Nhân bản register lái fanout lớn (timing, congestion, placement) | `set_register_replication -num_copies 3 [get_cells B_reg]` `[DC-SG 8-32]` |
| Không buffer net fanout cao (reset, scan_en, select) khi tổng hợp | `set_ideal_network [get_ports Reset]` `[DC-SG 6-88…6-92]` |
| Mô hình trễ của ideal network | `set_ideal_latency 1.4 …`, `set_ideal_transition 0.3 …` |
| Tránh `assign` trong netlist | `set_fix_multiple_port_nets -all -buffer_constants` (**trước compile**) |

Lưu ý ideal network:

- Thuộc tính ideal lan qua cổng tổ hợp **chỉ khi mọi chân vào** đều ideal, và dừng ở phần tử tuần tự.
- Net ideal: trễ 0, transition 0, C/R = 0, tự gán `dont_touch`, không tối ưu.
- Với WLM, buffer HFN rất sai, nên để dành cho layout. Ở layout phải **gỡ** ideal để buffer: `remove_ideal_network [get_ports scan_en]` `[ICC-LG Lab 1]`.

### 7.5 Flow compile khuyến nghị và cây quyết định `[DC-SG 6-55…6-59; DC-JA trang 4]`

```tcl
# --- Trước compile đầu ---
set_svf TOP.svf                                   ;# trước khi đọc RTL
# (đọc, link, check, ràng buộc, floorplan ...)
set_boundary_optimization <blocks> false          ;# nếu cần giữ chân cho verification
set_ungroup <top_level_hoặc_pipeline_blocks> false
set_scan_configuration -style multiplexed_flip_flop
set_dont_retime [get_cells U_Pipeline/R3_reg*] true
set_optimize_registers true -design "Pipeline1 Pipeline2"
group_path ... -critical_range <10%> -weight 5     ;# nếu I/O ràng buộc chưa chính xác
set_host_options -max_cores 4
set_fix_multiple_port_nets -all -buffer_constants

# --- Compile đầu ---
compile_ultra -scan -timing -retime [-no_boundary] [-no_autoungroup] [-congestion]
report_constraint -all_violators
report_timing
# Đạt → dừng. Chưa đạt → tiếp.

# --- Tập trung vào path vi phạm, incremental ---
group_path -name CRIT -from <start> -to <end> -critical_range <10% max delay> -weight 5
compile_ultra -scan -timing -retime -incremental
report_constraint -all_violators
# Vẫn vi phạm lớn → sửa RÀNG BUỘC hoặc RTL, làm lại từ đầu.
```

**Nguyên tắc cho mọi flow**: kiểm tra ràng buộc **sau mỗi bước** tối ưu, chỉ tiếp tục khi còn vi phạm `[DC-SG 6-99]`.

**Ví dụ chọn option từ spec** `[DC-LG Lab 6]`:

| Spec | Hành động |
|---|---|
| I/O là ước lượng, ràng buộc bảo thủ; phải đạt reg→reg | Tách INPUTS/OUTPUTS/COMBO; group clk: weight 5, critical range ~10 % |
| Giữ phân cấp block INPUT cho verification | `set_ungroup [get_designs INPUT] false` |
| Có block pipeline thuần | `set_optimize_registers true -design PIPELINE` |
| Output pipeline phải là register | `set_dont_retime [get_cells I_PIPELINE/z_reg*] true` |
| Vị trí register một block là cố định | `set_dont_retime [get_cells I_DONT_PIPELINE] true` |
| Được dời register ở những chỗ khác | `-retime` |
| Thiết kế timing-critical; DRC không được gây vi phạm timing | `-timing` |
| Nhóm test sẽ chèn scan sau | `-scan` |

Kết quả lab: còn vi phạm ở INPUTS nhưng reg→reg đạt → **dừng**. Không đáng tốn thời gian ép các path I/O đã ràng buộc bảo thủ.

### 7.6 DFT (lưu ý liên quan timing) `[DC-SG 6-139…6-144]`

- ATE phải điều khiển hoàn toàn clock và set/reset bất đồng bộ của mọi scan FF. Rủi ro: clock bị gating, clock chia tần, reset nội bộ có thể kích hoạt khi shift (TEST-116, các FF bị loại khỏi chuỗi scan, mất coverage).
- Chạy `dft_drc` sớm và thường xuyên; dùng AutoFix hoặc MUX reset ngoài vòng qua bộ đồng bộ reset.
- Flow: `compile_ultra -scan` → scan spec → `dft_drc` → `preview_dft` → `insert_dft` → `compile_ultra … -scan -incremental` → `dft_drc -coverage_estimate` → `write_scan_def`.

### 7.7 Kiểm tra tương đương sau tối ưu `[DC-LG Lab 6]`

- Retiming, ungroup, boundary optimization đều ghi vào SVF. Formality cần SVF; thiếu nó có thể **không chứng minh được** tương đương.
- "Accepted guidance" chỉ xác nhận từng biến đổi hợp lệ. Verify vẫn có thể fail dù 100 % accepted, hoặc pass dù có vài guidance bị reject.

---

## 8. Floorplan trong tổng hợp và congestion

### 8.1 Dữ liệu vật lý cho Topographical `[DC-SG 2-48…2-56, 12-3]`

5 loại: thư viện vật lý (Milkyway reference: view CEL đầy đủ, FRAM abstract cho P&R/DC-T, LM logic), technology file (.tf: lớp, via, luật DRC vật lý, đơn vị), TLU+ (bảng R/C, mô hình hiệu ứng UDSM), file map lớp (tên lớp tf ↔ TLU+), floorplan.

- `check_library` (nhất quán logic ↔ vật lý), `check_tlu_plus_files`.
- Đường dẫn thư viện tham chiếu được lưu tuyệt đối trong design library. Nếu đổi chỗ, dùng `set_mw_lib_reference`.

### 8.2 Ràng buộc floorplan

- Mặc định khi chưa có floorplan: lõi vuông, **utilization 60 %**, macro đặt cùng std cell, port tùy ý. Đủ cho lượt 1 `[DC-SG 2-58]`.
- Nếu biết trước floorplan khác nhiều so với mặc định → khai báo trước lượt 1 (có thể bỏ được lượt 2) `[DC-SG 2-59]`.
- `Utilization = (diện tích std cell + macro) / diện tích placement lõi × 100 %` `[DC-SG 2-57]`.
- Ràng buộc tương đối: `set_aspect_ratio` (cao/rộng, mặc định 1), `set_utilization`, `set_port_side`. Ràng buộc tuyệt đối: `set_placement_area`, `create_die_area`, `set_port_location`, `set_cell_location -fixed`, `create_placement_blockage`, `create_bounds`, … Ràng buộc **tuyệt đối thắng tương đối**.
- Floorplan thật: `read_floorplan` (giữ được voltage area, thông tin DEF chưa hỗ trợ) hoặc `extract_physical_constraints <file>.def`.
- DC-T chỉ làm **coarse placement** (cell có thể chồng nhau, không legalize), đủ để ước lượng RC `[DC-LG Lab 6]`. Chỉ có **soft** placement blockage có tác dụng trong DC-T.

### 8.3 Đồng bộ cài đặt DC-T với công cụ layout `[DC-SG 10-10…10-14]`

Các lệnh/biến không nằm trong DEF nhưng ảnh hưởng placement và congestion, phải đặt **giống nhau** ở cả hai công cụ: `create_bounds`, `create_rp_groups`, `placer_soft_keepout_channel_width`, `placer_max_cell_density_threshold`, `set_congestion_options`, `set_ignored_layers`.

- `placer_soft_keepout_channel_width`: không đặt cell vào kênh hẹp giữa macro với macro hoặc macro với biên lõi khi coarse placement (đơn vị µm).
- `placer_max_cell_density_threshold`: ép cell **gom lại** thay vì trải đều. Hữu ích cho thiết kế **pad-limited** (utilization lõi thấp, trải đều làm dây dài).
- `set_congestion_options -layer M7 -availability 0.3`: trừ hao tài nguyên đi dây cho net nguồn chưa có trong floorplan. **Bẫy: lệnh cộng dồn theo kiểu nhân**: 0,5 rồi 0,7 cho kết quả 35 % `[DC-SG 10-13 notes]`.
- `set_ignored_layers -min METAL1 -max METAL5`: bỏ qua lớp không dùng (hoặc dành để đi dây qua block).

### 8.4 Congestion

**Khái niệm** `[DC-SG 10-3…10-8]`: vùng lõi chia thành GRC (global routing cell); mỗi cạnh GRC có số track hữu hạn (M1/M3/M5… ngang, M2/M4/M6… dọc). Congestion = cần nhiều track hơn số có. Congestion nhẹ và cục bộ thì đi vòng (RC tăng nhẹ); nặng thì vi phạm timing hoặc không route được, phải sửa floorplan hoặc tệ hơn là sửa RTL.

**Đọc `report_congestion`** `[DC-SG 10-7, 10-9 notes]`:

```
Both Dirs: Overflow = 3621  Max = 13 (1 GRCs)  GRCs = 2247 (2.73%)
```

| Chỉ số | Ngưỡng cần lo |
|---|---|
| **Max** (overflow lớn nhất trên 1 cạnh GRC) | **≥ ~10** → rất có thể có net không route được (short/open) |
| **% cạnh GRC có overflow** | **≥ ~2 %** → route kém, ảnh hưởng SI và timing (rất phụ thuộc thiết kế) |
| Số GRC vi phạm | Dễ gây hiểu nhầm (100 GRC overflow 1 = 100 GRC overflow 50) |
| **Overflow / #GRC** | Chỉ số tốt để **so sánh hai phiên bản** (vd 3621/2247 = 1,61) |

**Chẩn đoán trên heat map** `[DC-SG 10-17; DC-JA trang 4]`:

- Congestion **quanh mép macro** → vấn đề **floorplan**.
- Congestion **trong vùng đặt std cell** → có thể do **RTL**. Dùng "List cells in congested region" để xem module nào.

**Thứ tự xử lý** `[DC-SG 10-18, 10-22, 10-23]`:

1. Sửa congestion do floorplan trước: dời macro, thêm/sửa placement blockage, đổi kích thước/hình dạng lõi, vị trí pad, cấu trúc nguồn. Sửa nhỏ thì incremental compile; sửa lớn thì compile lại từ RTL.
2. Phần không do floorplan: `compile_ultra -congestion` (netlist thân thiện routing: giảm cấu trúc kết nối dày, giảm dây và giao cắt, unshare logic dùng ở nhiều nơi như decoder địa chỉ, tái cấu trúc MUX, phân rã cây AND/OR theo vị trí chân).
3. Vẫn kẹt → tăng kích thước lõi.
4. Cuối cùng → sửa RTL.

**Cấu trúc RTL dễ gây congestion** `[DC-SG 10-21 notes]`: bảng tra (lookup table) viết bằng `case` lớn; cây MUX lớn (nhiều đường chọn, bus rộng → nhiều net fanout cao); tổng các tích lớn (ROM).

---

## 9. Dữ liệu bàn giao sang layout `[DC-SG 11-1…11-16]`

```tcl
set_fix_multiple_port_nets -all -buffer_constants   ;# TRƯỚC compile đầu
compile_ultra ...
set verilogout_no_tri true                          ;# tri → wire, tránh assign
change_names -rules verilog -hierarchy              ;# bỏ ký tự đặc biệt (\bus[7] → bus_7_)
write_scan_def -out TOP_scan.def                    ;# TRƯỚC khi ghi ddc để ddc chứa SCANDEF
write -f ddc     -hier -out mapped/TOP.ddc
write -f verilog -hier -out mapped/TOP.v
write_sdc mapped/TOP.sdc
```

- Công cụ layout có thể không xử lý được câu lệnh `assign` (từ multiple-port net, hằng, feed-through, khai báo `tri`) và ký hiệu escape `\` của tên có ký tự đặc biệt.
- `verilogout_no_tri` và `change_names` đặt **sau mọi tối ưu**, ngay trước khi ghi.
- `write_sdc` chỉ ghi ràng buộc (bỏ directive riêng của DC như `group_path`, `set_ungroup`, `set_cost_priority`, `set_optimize_registers`) và **khai triển** đối số (collection thành từng port, `load_of` thành số). Muốn ghi đủ mọi thứ: `write_script`.
- SCANDEF chỉ tự đi theo khi chuyển bằng **ddc**. Nếu layout đọc Verilog thì phải `read_def` file scandef riêng `[ICC-LG Lab 3]`.
- Với ICC, nên dùng SPG (`compile_ultra -spg` rồi `place_opt -spg`) để tương quan diện tích/timing tốt hơn và place_opt nhanh hơn `[DC-SG 12-10]`.

---

## 10. Layout với IC Compiler: từng bước và lưu ý

### 10.1 Data setup `[ICC-LG Lab 1]`

```tcl
create_mw_lib -technology $tech_file -mw_reference_library "$mw_path/sc $mw_path/io $mw_path/ram" \
              -bus_naming_style {[%d]} -open $my_mw_lib
import_designs $verilog_file -format verilog -top $top_design
set_tlu_plus_files -max_tluplus $tlup_max -min_tluplus $tlup_min -tech2itf_map $tlup_map
check_library ; check_tlu_plus_files ; list_libs
source derive_pg.tcl ; check_mv_design -power_nets      ;# nối logic VDD/VSS, kể cả tie
read_sdc $sdc_file
check_timing                 ;# không được có Warning/Error
report_timing_requirements   ;# biết có false/multicycle path nào, áp ở đâu
report_disable_timing        ;# timing arc bị tắt? hỏi lại nhóm tổng hợp
report_case_analysis         ;# đang ở chế độ functional hay test?
report_clock ; report_clock -skew   ;# trước CTS: clock KHÔNG propagated, có mô hình skew/latency
source opt_ctrl.tcl
# sanity check ZIC (mục 6.5)
remove_ideal_network [get_ports scan_en]
save_mw_cel -as TOP_data_setup
```

- **Biến không lưu theo CEL.** Mỗi phiên mới phải nạp lại TLU+ và script điều khiển tối ưu (hoặc đặt trong file setup khởi động).
- Dùng `set_min_library <max>.db -min_version <min>.db` để setup dùng thư viện chậm, hold dùng thư viện nhanh.
- Cảnh báo `check_library` về cell chỉ có ở thư viện vật lý (feed-through, pad nguồn, tap) thường bỏ qua được. Thiếu std cell/macro/pad thật thì phải sửa thư viện.
- Lưu CEL sau mỗi giai đoạn (`floorplanned`, `placed`, `cts`, `routed`) để quay lại được.

### 10.2 Design planning (floorplan, nguồn) `[ICC-LG Lab 2]`

1. Tạo cell chỉ có ở mức vật lý (pad nguồn, góc), đặt vị trí pad. Pad có offset thì đặt trước, phần còn lại chia đều.
2. Khởi tạo floorplan: utilization lõi (lab dùng 0,8), khoảng cách lõi–pad.
3. Chèn pad filler: **liệt kê filler lớn trước** (nếu không, khoảng 1000 µm sẽ bị lấp bằng 200 cell 5 µm). Nối logic P/G, `create_pad_rings`.
4. **Đặt tay macro nối trực tiếp với pad** (PLL gần pad clock của nó), căn lề, xoay/lật cho dây ngắn, rồi **khóa** (`set_dont_touch_placement`).
5. Virtual-flat placement: `set_fp_placement_strategy -sliver_size 10` (không đặt cell vào kênh < 10 µm), `create_fp_placement -timing_driven -no_hierarchy_gravity` (layout phẳng thì bỏ ảnh hưởng phân cấp logic).
6. Ràng buộc macro: gần mép chip, gom nhóm macro cùng loại, giới hạn hướng xoay; **hard keepout ~10 µm quanh macro** (dễ làm ring nguồn, tránh congestion và DRC quanh macro). Khóa mọi macro sau khi hài lòng.
7. Ring P/G quanh nhóm macro, sau đó **Power Network Synthesis**: mục tiêu IR drop = **10 % điện áp ở V max** (lab: 1,32 V thay vì 1,2 V danh định), power budget theo spec. Tính số và độ rộng strap, ring rồi `commit_fp_rail`.
   - VSS mặc định thừa kế số/độ rộng strap của VDD, nên IR của VSS có thể khác VDD.
8. Nối chân nguồn macro (`preroute_instances`) và rail std cell (`preroute_standard_cells -fill_empty_rows -remove_floating_pieces`). Phân tích lại (PNA): IR thực tế **thấp hơn** ước lượng PNS nhờ rail std cell.
9. Chặn đặt cell dưới strap: `set_pnet_options -complete "METAL4 METAL5"`. Chỉ `legalize_fp_placement` thì nhiều cell bị đẩy, sinh **congestion nghiêm trọng**, nên **chạy lại VF placement**.
10. **Global route thật trước khi xem timing** (`route_zrt_global`). Không route thì timing dựa trên "virtual route" (ước lượng trực giao, không có thông tin lớp/congestion), kém tương quan với detail route. Sửa bằng `optimize_fp_timing -fix_design_rule`.
11. Xóa std cell, `write_def` floorplan cho DC-T lượt 2. `set_pnet_options` **không nằm trong DEF**, phải đặt lại.

- Thiết kế **pad-limited**: kích thước chip do số pad quyết định, không phải do số cell (lõi trống, cell thưa).

### 10.3 Placement `[ICC-LG Lab 3]`

Trước place:

- Khóa lại toàn bộ macro (phòng trường hợp quên khóa sau thay đổi phút chót): `set_dont_touch_placement [all_macro_cells]`.
- `report_ignored_layers` (không có lớp bị bỏ ngoài ý muốn), `report_pnet_options`.
- Keepout: `physopt_hard_keepout_distance` (vd 5 µm, không bao giờ đặt cell trong vùng này kể cả khi tối ưu), `placer_soft_keepout_channel_width` (vd 15 µm, chỉ khi coarse placement).
- **NDR cho clock ảnh hưởng congestion, nên đặt trước placement** (ví dụ double spacing, clock đi M3–M6).
- `check_physical_design -stage pre_place_opt`, `check_physical_constraints`.
- `read_def` scandef để reorder scan chain (`report_scan_chain` phải có nội dung).
- Công suất: ưu tiên SAIF từ mô phỏng, thiếu thì nạp toggle rate. Leakage opt mặc định bật (không có multi-Vt vẫn giảm được nhờ downsize/bỏ buffer). `set_power_options -low_power_placement true`.

Chạy và phân tích:

```tcl
place_opt -area_recovery -optimize_dft -power [-congestion]
report_congestion -grc_based -by_layer -routing_stage global [-search_repair]
report_design -physical ; report_qor ; report_power
set_power_options -dynamic true
psynopt -area_recovery -power                ;# tối ưu incremental
```

- `-search_repair` cho bản đồ congestion chính xác hơn. Overflow rải rác thì thường chấp nhận được; tập trung một vùng thì phải xử lý.
- `place_opt` mặc định **chỉ sửa setup, bỏ qua hold**. Hold xử lý ở CTS.

### 10.4 Clock tree synthesis `[ICC-LG Lab 4]`

Chuẩn bị:

- `report_clock -skew -attributes`, `report_clock_tree -summary`. Trước CTS thường thấy nhiều vi phạm hold, sẽ sửa sau CTS.
- CTS chỉ cân bằng skew tới **stop pin** (mặc định là chân clock của phần tử tuần tự). Chân Select của MUX bị coi là `implicit_exclude_pin`. Nếu cần cân bằng (ví dụ giao tiếp DDR: clock lái chân S của MUX ra pad) thì khai báo:

```tcl
set_clock_tree_exceptions -stop_pins {I_SDRAM_TOP/I_SDRAM_IF/sd_mux_*/S}
set_clock_tree_options -target_skew 0.1          ;# skew 0 thường không cần, nới ra CTS nhanh hơn
set_clock_uncertainty 0.1 [all_clocks]           ;# chỉ còn jitter/margin, đổi TRƯỚC -only_psyn
set_clock_tree_references -references {bufbd1 bufbd2 bufbd4 bufbd7 bufbdf}
define_routing_rule CLOCK_DOUBLE_SPACING -spacings {METAL3 0.42 METAL4 0.63 METAL5 0.82}
set_clock_tree_options -routing_rule CLOCK_DOUBLE_SPACING -layer_list {METAL3 METAL5} \
                       -use_default_routing_for_sinks 1
check_physical_design -stage pre_clock_opt ; check_clock_tree
set_delay_calculation -clock_arnoldi              ;# mô hình Arnoldi chính xác hơn Elmore cho net clock
```

- Chọn buffer CTS có **rise/fall cân bằng**. Nên chỉ định danh sách buffer cho cả 3 pha (DRC buffering, sizing, delay insertion).
- Phải đổi uncertainty trước bước tối ưu sau CTS, nếu không skew ước lượng bị tính **hai lần** (một lần trong uncertainty, một lần thật).
- Cảnh báo CTS-821 (generated clock không truy về master) có thể là chủ ý khi đặt stop pin cắt đường.

Chạy (theo Reference Methodology):

```tcl
clock_opt -only_cts -no_clock_route
report_clock_tree -summary                 ;# skew GLOBAL (CTS tối ưu theo cái này)
report_clock_timing -type skew             ;# skew LOCAL giữa cặp FF có path chung, có tính derate
set_fix_hold [all_clocks]                  ;# không đặt thì KHÔNG sửa hold
set physopt_area_critical_range 0.2        ;# giữ 0.2 ns margin khi area recovery, dành cho crosstalk
extract_rc
clock_opt -only_psyn -area_recovery -optimize_dft -no_clock_route
route_zrt_group -all_clock_nets -reuse_existing_global_route true
```

- Sau CTS, clock **tự chuyển sang propagated**: latency thật thay cho giá trị ideal trong SDC.
- **Skew global** (`report_clock_tree`) = chênh lệch insertion delay lớn nhất và nhỏ nhất trong miền, kể cả cặp không liên quan, không tính `set_timing_derate`. **Skew local** (`report_clock_timing`) = giữa hai FF có chung path, có tính derate, nên phản ánh đúng hơn skew xấu nhất thật.
- Sửa hold chèn buffer nên diện tích tăng nhẹ. Area recovery giảm bớt phần tăng này.
- Area recovery = downsize path có slack dương cho tới khi slack về 0. Đặt area critical range để chừa margin cho giai đoạn route (crosstalk).

### 10.5 Routing `[ICC-LG Lab 5]`

Kiểm tra trước route:

```tcl
list_libs                                  ;# mỗi thư viện max có bản min tương ứng
report_constraint -all
all_ideal_nets                             ;# phải rỗng
all_high_fanout -nets -threshold 501       ;# không còn HFN chưa buffer
report_preferred_routing_direction ; report_tlu_plus_files
check_legality
verify_pg_nets                             ;# lỗi điển hình: cell chèn sau khi làm rail → hở VDD
preroute_standard_cells -remove_floating_pieces   ;# sửa lỗi trên rồi verify lại
```

Route:

```tcl
set_route_zrt_common_options -post_detail_route_redundant_via_insertion medium
set_route_zrt_detail_options -optimize_wire_via_effort_level medium
route_opt -initial_route_only
# kiểm tra: report_clock_tree -summary, report_clock_timing -type skew, report_qor, report_constraint -all
route_opt -skip_initial_route -power       ;# tối ưu sau route, không xé bỏ route ban đầu
derive_pg_connection ...                   ;# cập nhật nối logic P/G sau route
verify_zrt_route ; verify_lvs ; report_design_physical -route   ;# tỉ lệ double via (~90 %)
```

- Chèn via kép **đồng thời** khi detail route giúp via kép luôn cập nhật theo mọi thay đổi route (ECO, incremental).
- `route_opt` dùng chế độ **timing-driven riêng** của nó (true) dù các option global/track/detail báo false. Nếu người dùng tự đặt `-timing_driven false` ở cả 3 option thì timing-driven bị tắt thật.
- Còn vi phạm timing/DRC logic: `psynopt` với focus phù hợp (`-only_design_rule`, `-in_place_size_only`, `-size_only`). Còn vi phạm DRC vật lý: `route_zrt_detail -incremental true`.

### 10.6 Chip finishing (thứ tự quan trọng) `[ICC-LG Lab 6]`

Cần cho 90 nm trở xuống, **quan trọng ở 65 nm trở xuống** (yield và hiệu năng). Trước mỗi bước phải sạch DRC/LVS/constraint.

1. **Giảm critical area** (yield do hạt bụi): `report_critical_area -fault_type short` → `spread_zrt_wires` (đẩy dây lệch track để tăng khoảng cách); `-fault_type open` → `widen_zrt_wires`. Lưu báo cáo trước/sau (file `output_heatmap` bị ghi đè).
2. **Antenna**: nạp luật antenna, `verify_zrt_route`, bật `-insert_diodes_during_routing true`, `route_zrt_detail -incremental true`. Diode có chân VDD/VSS chạm rail nên **LVS báo short** cho tới khi `derive_pg_connection`.
3. **Std cell filler** (liên tục rail nguồn và giếng N/P): sau mọi route, trước metal fill. **Filler có metal trước, không metal sau**. Filler có metal gây DRC sẽ tự bị xóa.
4. **Redundant via** (tùy chọn nếu đã làm khi route). Effort cao tăng tỉ lệ nhưng sinh nhiều jog, không tốt cho lithography ở node tiên tiến.
5. **Metal fill** (mật độ kim loại) là **bước gần cuối**: chiếm gần hết tài nguyên route còn lại, nên làm sau mọi route, tối ưu và sửa antenna. Signoff nên dùng công cụ verification chuyên dụng. `insert_metal_filler -routing_space 2 -timing_driven`.
6. `derive_pg_connection` lần cuối cho mọi cell thêm vào; `verify_zrt_route`, `verify_lvs`, `report_constraint`; `write_stream` ra GDSII/OASIS.

---

## 11. Bảng tra: triệu chứng → nguyên nhân → cách xử lý

| Triệu chứng | Nguyên nhân thường gặp | Cách xử lý |
|---|---|---|
| WNS rất lớn (> 20–30 % chu kỳ) ở path input/output | I/O over-constrain, budget sai, path tổ hợp chung ràng buộc với path tuần tự | Xem lại input/output delay; virtual clock + false path cho path tổ hợp (5.3); tách path group I/O |
| Reg→reg vi phạm nhẹ mà không được tối ưu | Cùng group với path I/O vi phạm nặng; critical range = 0 | `group_path` tách I/O; group clock `-critical_range` ≤10 %, `-weight 5`; compile incremental |
| Nhiều path gần critical còn vi phạm (TNS lớn) | Chỉ tối ưu path xấu nhất | Critical range; group riêng cho path quan trọng |
| Path vi phạm vì DRC fixing (buffer chèn trên path critical) | DRC ưu tiên cao hơn delay | `-timing` hoặc `set_cost_priority -delay`; DRC còn lại để layout xử lý |
| Path qua nhiều tầng logic sau datapath lớn | Một tầng pipeline quá chậm | `-retime`; `set_optimize_registers` cho pipeline; thêm tầng pipeline trong RTL |
| Logic qua ranh giới block không gộp được | Phân hoạch kém, `set_ungroup false` hoặc `-no_boundary` | Gom glue logic; cho phép auto-ungroup/boundary opt nếu không cần giữ chân |
| Net fanout lớn (reset, enable, scan_en) làm hỏng timing khi tổng hợp | Buffer HFN với mô hình dây sai | `set_ideal_network` khi tổng hợp; gỡ ở layout và để công cụ layout buffer |
| Fanout lớn từ một register trên path critical | Một FF lái quá nhiều | `set_register_replication`; logic duplication tự động cho phần tổ hợp |
| Path multicycle vẫn bị ràng buộc 1 chu kỳ / hold vô lý | Thiếu multicycle hoặc thiếu `-hold N-1` | `set_multicycle_path -setup N` + `-hold N-1`; `report_timing_requirements -ignored` |
| Path giữa hai miền clock bất đồng bộ vi phạm | Thiếu clock group | `set_clock_groups -asynchronous`; kiểm tra bộ đồng bộ trong RTL |
| Hai clock qua MUX chỉ được phân tích một clock | Mặc định 1 clock/register | `timing_enable_multiple_clocks_per_reg true` + clock groups |
| Exception "không có tác dụng" | Exception không hợp lệ, không có cảnh báo | `report_timing_requirements -ignored`, sửa đối tượng, `reset_path` |
| Kết quả tổng hợp tốt nhưng layout xấu | WLM, thiếu floorplan, cài đặt DC-T khác layout | Topographical + floorplan thật (lượt 2); đồng bộ keepout/bounds/congestion options/ignored layers; SPG |
| Congestion quanh mép macro | Floorplan | Dời macro, keepout/blockage, sliver size, đổi kích thước lõi |
| Congestion trong vùng std cell | Cấu trúc RTL (MUX lớn, case LUT, ROM), utilization cao | `compile_ultra -congestion`; tăng lõi; sửa RTL |
| Congestion sau khi chặn cell dưới strap | Legalize đẩy quá nhiều cell | Chạy lại placement thay vì chỉ legalize |
| Timing trước route lạc quan, sau route xấu | Phân tích bằng virtual route; crosstalk | Global route trước khi đánh giá; chừa area critical range; `route_opt` |
| Hold vi phạm hàng loạt sau CTS | Bình thường: chưa bật sửa hold | `set_fix_hold [all_clocks]` rồi `clock_opt -only_psyn` |
| Skew báo cáo hai lệnh khác nhau | Global và local skew, có/không derate | Dùng `report_clock_timing` để đánh giá skew thật |
| LVS short VDD/VSS sau chèn diode/filler | Chưa nối logic P/G cho cell mới | `derive_pg_connection` |
| Kết quả kiểm tra tương đương fail sau retime/ungroup | Thiếu SVF | `set_svf` trước khi đọc RTL; đưa SVF cho công cụ formal |
| Netlist có `assign` hoặc tên `\bus[7]` làm hỏng công cụ sau | Multiple port net, `tri`, ký tự đặc biệt | `set_fix_multiple_port_nets` trước compile; `verilogout_no_tri`; `change_names` |

---

## 12. Đối chiếu sang flow của dự án (Yosys / OpenSTA / LibreLane)

> Bảng dưới là đối chiếu **khái niệm**. Tên lệnh OpenSTA và tên biến LibreLane nên kiểm tra lại
> với tài liệu đúng phiên bản đang dùng (dự án ghi nhận LibreLane 3.0.14) trước khi đưa vào script.

### 12.1 Khái niệm dùng chung

- SDC (create_clock, set_clock_uncertainty/latency/transition, set_input/output_delay, set_driving_cell, set_load, set_false_path, set_multicycle_path, set_clock_groups, group_path) là chuẩn chung. Mọi lưu ý ở mục 3–5 (`-add_delay`, `-clock_fall`, hold = setup − 1, tách uncertainty setup/hold, generated clock không thừa kế latency, virtual clock, …) **áp dụng nguyên vẹn** cho OpenSTA.
- Quy tắc "uncertainty trước CTS gồm skew; sau CTS chỉ jitter + margin, clock chuyển propagated" áp dụng cho STA trên netlist Yosys (ideal) và STA sau layout (netlist + SPEF, propagated).
- Phân tích nhiều corner (thư viện chậm cho setup, nhanh cho hold) tương ứng `set_min_library` của ICC. File `flow/sta/sta.tcl` của dự án đã chạy 3 corner.

### 12.2 Bảng tương đương (gần đúng)

| Synopsys (tài liệu) | Flow mở (gợi ý tương đương) |
|---|---|
| `report_constraint -all_violators` | OpenSTA: `report_check_types -violators` (kèm `-max_slew -max_capacitance -max_fanout`); `report_worst_slack`, `report_tns` |
| `report_timing -max_paths/-nworst/-input_pins/-nets/-trans` | OpenSTA: `report_checks -path_delay max\|min -group_count N -endpoint_count M -fields {capacitance slew input_pins nets fanout} -digits 3` |
| `check_timing` | OpenSTA: `check_setup` |
| `report_clock_timing -type skew` | OpenSTA: `report_clock_skew` |
| `set_propagated_clock` sau CTS | Như nhau trong SDC cho STA sau layout |
| `compile_ultra` (map effort, CPR, datapath) | Yosys: `synth` + ABC; chiến lược tổng hợp trong LibreLane (ví dụ `SYNTH_STRATEGY` kiểu AREA/DELAY) |
| `set_utilization`, `set_aspect_ratio` | LibreLane: `FP_CORE_UTIL`, tỉ lệ khung; với Tiny Tapeout kích thước tile là cố định |
| Mật độ placement (`placer_max_cell_density_threshold`) | LibreLane: mật độ đích placement (`PL_TARGET_DENSITY_PCT`) |
| `place_opt`, `clock_opt`, `route_opt` | OpenROAD: global/detail placement + resizer repair (design/timing), CTS (TritonCTS), global/detail route (FastRoute/TritonRoute), repair timing sau CTS/GRT |
| `set_fix_hold` + `clock_opt -only_psyn` | Bước repair timing hold sau CTS của OpenROAD/LibreLane |
| `report_congestion` (GRC overflow) | Báo cáo congestion/overflow của global route trong OpenROAD |
| `set_ideal_network` | Yosys/LibreLane không buffer khi tổng hợp như DC; buffer net fanout cao do resizer ở bước placement |
| Antenna, filler, metal fill, `verify_lvs` | LibreLane: chèn diode, fill/tap cell, Magic/KLayout DRC, Netgen LVS |
| Formality + SVF | Kiểm tra tương đương (vd Yosys/EQY) trong `flow/lec` |

### 12.3 Áp dụng cho APB-UART (pclk 25 MHz, chu kỳ 40 ns)

- Ở 25 MHz trên sky130, reg→reg thường dư slack lớn. Rủi ro nằm ở **ràng buộc sai**, **hold sau CTS** và **reset bất đồng bộ (recovery/removal)** hơn là ở setup.
- SDC hiện có (`flow/constraints/*.sdc`) đã theo các nguyên tắc trong tài liệu: tách uncertainty setup/hold, transition clock, I/O budget theo % chu kỳ ghi rõ là giả định, `set_false_path -hold` cho input UART bất đồng bộ đi qua 2FF, giữ ràng buộc reset để kiểm tra recovery/removal, có driving cell và tải output. Khi sửa SDC, giữ đúng các điểm này.
- Khi báo cáo: luôn ghi số I/O delay nào là **giả định** (budget) và số nào **đo được**. Vi phạm ở path I/O bị budget bảo thủ không đáng ưu tiên bằng vi phạm reg→reg (bài học Lab 6).
- Sau layout: chạy STA trên netlist + SPEF với clock propagated, uncertainty chỉ còn jitter/margin, cả corner chậm (setup) và nhanh (hold). Đọc skew local, không chỉ skew global.
- Nếu sau này có clock thứ hai (ví dụ SCK của SPI trong wrapper Tiny Tapeout): khai báo clock riêng; `set_clock_groups -asynchronous` với pclk nếu không cùng nguồn; xác nhận bộ đồng bộ trong RTL; `report_checks` riêng cho từng group.

---

## 13. Checklist rút gọn

**Trước tổng hợp**

- [ ] RTL: phép toán trong cùng `if/case`, không ép share/ngoặc thừa, không đặt phép toán trong `for` khi tránh được; pipeline ở block riêng; ranh giới block có register; không glue logic ở top; tránh MUX/case/ROM khổng lồ.
- [ ] `set_svf` trước khi đọc RTL.
- [ ] `link` và `check_design` tường minh, dừng nếu lỗi.
- [ ] SDC: `reset_design`; clock (đơn vị thời gian), uncertainty tách setup/hold, latency source + network, transition; generated clock có latency riêng; virtual clock khi cần; I/O delay (bỏ port clock, `-add_delay`, `-clock_fall`); driving cell + load; operating condition.
- [ ] Exception: false path / clock groups đúng loại (logically / physically / asynchronous), multicycle setup N + hold N−1; `report_timing_requirements -ignored` rỗng.
- [ ] `check_timing`, `report_port -verbose`, `report_clock -skew` sạch.
- [ ] Floorplan (Topographical): utilization, blockage, vị trí port/macro; cài đặt keepout/congestion options trùng với layout.
- [ ] Path group: I/O tách riêng nếu ước lượng; reg→reg critical range ≤10 %, weight 5.

**Compile và phân tích**

- [ ] `compile_ultra` với option đúng spec (`-scan`, `-timing`, `-retime`, `-no_boundary`, `-no_autoungroup`, `-congestion`).
- [ ] `report_constraint -all_violators` → `report_timing` → group_path → incremental (giữ `-scan`).
- [ ] Vẫn vi phạm lớn → sửa ràng buộc/RTL, không cố vặn option.
- [ ] Congestion: Max overflow < ~10, % GRC overflow < ~2 %; phân biệt floorplan và RTL.
- [ ] Bàn giao: `set_fix_multiple_port_nets` (trước compile), `verilogout_no_tri`, `change_names`, `write_scan_def` trước ddc, `write_sdc`, SVF, kiểm tra tương đương.

**Layout**

- [ ] Setup: TLU+ max/min, `check_library`, nối P/G, `read_sdc`, các report kiểm tra, ZIC sanity, gỡ ideal network; nạp lại biến mỗi phiên.
- [ ] Floorplan: pad filler lớn trước; macro nối pad đặt tay và khóa; keepout macro; PNS với IR 10 % ở V max; rail std cell; chặn cell dưới strap rồi place lại; global route trước khi đánh giá timing.
- [ ] Place: khóa macro, NDR clock trước place, scandef, `place_opt -area_recovery -optimize_dft -power`, congestion `-search_repair`.
- [ ] CTS: stop pin khi cần, target skew hợp lý, uncertainty chỉ còn jitter (trước `-only_psyn`), buffer rise/fall cân bằng, NDR, `set_fix_hold`, area critical range, kiểm tra skew local.
- [ ] Route: không ideal net/HFN, `check_legality`, `verify_pg_nets`, via kép đồng thời, `route_opt` hai bước, `verify_zrt_route` + `verify_lvs`.
- [ ] Finishing: critical area → antenna (diode + nối P/G) → filler (metal rồi không metal) → redundant via → metal fill → DRC/LVS/timing cuối → GDSII.
