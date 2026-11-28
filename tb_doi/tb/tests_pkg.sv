// tests_pkg — tiện ích dùng chung cho các test, thân test (tests/t_p*.sv, bộ đội tests/t_d*.sv), bảng mã test → task,
// run(): đọc +TEST, +SEED, tạo tác nhân, chạy test dưới watchdog rồi gọi tb_pkg::report().
`timescale 1ns/1ps
package tests_pkg;
  import tb_pkg::*;
  import apb_master_pkg::*;
  import reg_model_pkg::*;
  import uart_ext_tx_pkg::*;
  import uart_ext_rx_pkg::*;
  import scoreboard_pkg::*;
  import coverage_pkg::*;

  ApbMaster  apb;
  RegModel   rm;
  UartExtTx  utx;
  UartExtRx  urx;
  Scoreboard sb;
  Coverage   cov;
  virtual apb_if  vapb;
  virtual uart_if vuart;

  localparam real POLL_NS = 200.0;   // bước chờ khi đợi khung của UartExtRx
  real poll_gap_ns = 0.0;            // nghỉ giữa hai lần đọc STAT trong wait_stat (0 = đọc liên tục)

  // ----- Reset và truy cập thanh ghi qua mô hình -----
  task automatic tb_start(int reset_cycles = 3);
    apb.reset(reset_cycles);
    rm.reset();
    urx.flush();
  endtask

  task automatic wr(input logic [11:0] addr, input logic [31:0] data, input logic [3:0] strb = 4'hF, input bit exp_err = 1'b0);
    apb.write(addr, data, strb, exp_err);
    if (!exp_err) rm.apply_write(addr, strb, data);
  endtask

  task automatic rd(input logic [11:0] addr, output logic [31:0] data, input bit exp_err = 1'b0);
    apb.read(addr, data, exp_err);
    if (addr == ADDR_STAT && !exp_err) rm.observe_stat(data);
  endtask

  task automatic rd_chk(input logic [11:0] addr, input logic [31:0] exp, input string tag);
    logic [31:0] d;
    rd(addr, d);
    check_eq(d, exp, tag);
  endtask

  task automatic rd_stat(output logic [31:0] s);
    rd(ADDR_STAT, s);
  endtask

  // Đọc lại 5 thanh ghi RW/CTRL và so với mô hình
  task automatic check_model_regs(string tag);
    rd_chk(ADDR_TXDATA, rm.exp_read(ADDR_TXDATA), {tag, ": TXDATA"});
    rd_chk(ADDR_CFG,    rm.exp_read(ADDR_CFG),    {tag, ": CFG"});
    rd_chk(ADDR_CTRL,   32'h0,                    {tag, ": CTRL"});
    rd_chk(ADDR_BAUD,   rm.exp_read(ADDR_BAUD),   {tag, ": BAUD"});
    rd_chk(ADDR_IER,    rm.exp_read(ADDR_IER),    {tag, ": IER"});
  endtask

  // Chọn tốc độ và dạng khung cho DUT và cho UartExtRx (độ dài bit danh định)
  task automatic uart_setup(frame_cfg_t c, int baud_idx);
    wr(ADDR_BAUD, {16'h0, BAUD_REG[baud_idx]});
    wr(ADDR_CFG, cfg_word(c));
    urx.configure(c, bit_ns(BAUD_RATE[baud_idx]));
  endtask

  task automatic tx_char(logic [7:0] d);
    wr(ADDR_TXDATA, {24'h0, d});
    wr(ADDR_CTRL, CTRL_START_TX);
  endtask

  // Reset mềm: ghi CTRL.soft_rst rồi để trống 2 chu kỳ (spec 6.5: lệnh APB bình thường từ chu kỳ thứ 3)
  task automatic soft_reset();
    wr(ADDR_CTRL, CTRL_SOFT_RST);
    apb.idle(2);
    rm.reset();
  endtask

  // Chờ một bit của STAT bằng val, đọc STAT liên tục (back-to-back); ok = 0 khi quá timeout
  task automatic wait_stat(input int bitpos, input bit val, input real timeout_ns, output bit ok, output logic [31:0] s);
    real t_lim = $realtime + timeout_ns;
    ok = 1'b0;
    forever begin
      rd_stat(s);
      if (s[bitpos] === val) begin
        ok = 1'b1;
        return;
      end
      if ($realtime > t_lim) return;
      if (poll_gap_ns > 0.0) #(poll_gap_ns);
    end
  endtask

  task automatic wait_tx_done(input real timeout_ns, input string tag);
    bit ok;
    logic [31:0] s;
    wait_stat(ST_TX_DONE, 1'b1, timeout_ns, ok, s);
    check(ok, {tag, ": tx_done không lên 1 trong thời hạn"});
  endtask

  task automatic wait_rx_done(input real timeout_ns, input string tag, output logic [31:0] s);
    bit ok;
    wait_stat(ST_RX_DONE, 1'b1, timeout_ns, ok, s);
    check(ok, {tag, ": rx_done không lên 1 trong thời hạn"});
  endtask

  // Lấy khung kế tiếp mà UartExtRx đã thu
  task automatic get_frame(input real timeout_ns, input string tag, output bit ok, output rx_frame_t f);
    real t_lim = $realtime + timeout_ns;
    while (urx.pending() == 0 && $realtime < t_lim) #(POLL_NS);
    if (urx.pending() > 0) begin
      f  = urx.frames.pop_front();
      ok = 1'b1;
    end else begin
      ok = 1'b0;
      err({tag, ": không thu được khung trên tx trong thời hạn"});
    end
  endtask

  // Khung thu được đúng dữ liệu, parity, stop bit; độ rộng bit trung bình lệch ≤ ±1,0 % (spec 4.3). Mỗi sườn trên tx
  // bị lượng tử hoá theo pclk nên phép đo qua k_last bit có sai số tới T_PCLK/(k_last·b); dung sai cộng thêm phần này.
  function automatic void check_frame(rx_frame_t f, logic [7:0] exp, frame_cfg_t c, real b, string tag);
    real dev = (f.bit_avg - b) / b;
    real tol = 0.01 + ((f.k_last > 0) ? T_PCLK_NS / (real'(f.k_last) * b) : 0.0);
    check(f.start_ok, {tag, ": start bit không giữ 0 ở giữa bit"});
    check_eq({24'h0, f.data}, {24'h0, data_mask(c, exp)}, {tag, ": dữ liệu trên tx"});
    check(f.par_ok,  {tag, ": bit parity sai"});
    check(f.stop_ok, {tag, ": stop bit bằng 0"});
    check(f.k_last > 0 && dev >= -tol && dev <= tol,
          $sformatf("%s: độ rộng bit trung bình %.1f ns, danh định %.1f ns, lệch %.2f %% (k=%0d, dung sai %.2f %%)",
                    tag, f.bit_avg, b, 100.0 * dev, f.k_last, 100.0 * tol));
  endfunction

  // Phát một ký tự và kiểm trên tx; chờ tx_done
  task automatic tx_and_check(logic [7:0] d, frame_cfg_t c, real b, string tag);
    rx_frame_t f;
    bit ok;
    real fr = real'(frame_bits(c)) * b;
    tx_char(d);
    wait_tx_done(3.0 * fr + 10_000.0, tag);
    get_frame(2.0 * fr, tag, ok, f);
    if (ok) check_frame(f, d, c, b, tag);
  endtask

  // Nhận một ký tự từ bên ngoài, đối chiếu STAT và RXDATA, rồi kiểm cờ đã xoá
  task automatic rx_and_check(logic [7:0] d, frame_cfg_t c, real b, string tag,
                              bit inj_par = 1'b0, bit inj_s1 = 1'b0, bit inj_s2 = 1'b0);
    logic [31:0] s, r;
    real fr = real'(frame_bits(c)) * b;
    sb.expect_frame(data_mask(c, d), c.parity_en & inj_par, inj_s1 | (c.stop_bits & inj_s2), 1'b0, tag);
    utx.send(d, c, b, inj_par, inj_s1, inj_s2, 1.0);
    wait_rx_done(fr + 10_000.0, tag, s);
    rd(ADDR_RXDATA, r);
    sb.check_rx(r, s);
    rd_stat(s);
    check(s[ST_RX_DONE] === 1'b0 && s[ST_PARITY_ERR] === 1'b0 && s[ST_FRAME_ERR] === 1'b0 && s[ST_OVERRUN] === 1'b0,
          $sformatf("%s: STAT=0x%02h còn cờ sau khi đọc RXDATA", tag, s[7:0]));
  endtask

  // Chuỗi giao dịch ngẫu nhiên tới thanh ghi hợp lệ và địa chỉ sai, dự đoán pslverr và prdata bằng mô hình;
  // không ghi start_tx, soft_rst để tx_done = 1 và rx_busy = 0 trong suốt chuỗi
  task automatic random_xfers(int n, string tag);
    logic [11:0] a;
    logic [31:0] wdata, d, exp;
    logic [3:0]  strb;
    bit write, exp_err;
    int e;
    for (int i = 0; i < n; i++) begin
      if ($urandom_range(0, 9) < 7) a = REG_ADDR[$urandom_range(0, NREG - 1)];
      else a = 12'($urandom);
      write = $urandom_range(0, 1);
      wdata = $urandom;
      strb  = 4'($urandom);
      if (a == ADDR_CTRL) begin
        wdata[0] = 1'b0;
        wdata[8] = 1'b0;
      end
      e = rm.predict_err(a, write, strb, wdata);
      exp_err = (e != E_NONE);
      cov.sample_err(e);
      if (write) begin
        apb.write(a, wdata, strb, exp_err);
        if (!exp_err) rm.apply_write(a, strb, wdata);
      end else begin
        apb.read(a, d, exp_err);
        exp = rm.is_valid_addr(a) ? rm.exp_read(a) : 32'h0;
        check_eq(d, exp, $sformatf("%s: giao dịch %0d đọc 0x%03h", tag, i, a));
      end
    end
  endtask

  // ----- Thân test -----
  `include "tests/h_lib.sv"
  `include "tests/t_p1_1.sv"
  `include "tests/t_p1_2.sv"
  `include "tests/t_p1_3.sv"
  `include "tests/t_p2_1.sv"
  `include "tests/t_p2_2.sv"
  `include "tests/t_p2_3.sv"
  `include "tests/t_p3_1.sv"
  `include "tests/t_p3_2.sv"
  `include "tests/t_p3_3.sv"
  `include "tests/t_p3_4.sv"
  `include "tests/t_p4_1.sv"
  `include "tests/t_p4_2.sv"
  `include "tests/t_p4_3.sv"
  `include "tests/t_p4_4.sv"
  `include "tests/t_p4_5.sv"
  `include "tests/t_p5_1.sv"
  `include "tests/t_p5_2.sv"
  `include "tests/t_p6_1.sv"
  `include "tests/t_p6_2.sv"
  `include "tests/t_p7_1.sv"
  `include "tests/d_lib.sv"
  `include "tests/t_d1_01.sv"
  `include "tests/t_d1_02.sv"
  `include "tests/t_d1_03.sv"
  `include "tests/t_d1_04.sv"
  `include "tests/t_d1_05.sv"
  `include "tests/t_d1_06.sv"
  `include "tests/t_d1_07.sv"
  `include "tests/t_d1_08.sv"
  `include "tests/t_d1_09.sv"
  `include "tests/t_d1_10.sv"
  `include "tests/t_d1_11.sv"
  `include "tests/t_d1_12.sv"
  `include "tests/t_d2_01.sv"
  `include "tests/t_d2_02.sv"
  `include "tests/t_d2_03.sv"
  `include "tests/t_d2_04.sv"
  `include "tests/t_d2_05.sv"
  `include "tests/t_d2_06.sv"
  `include "tests/t_d2_07.sv"
  `include "tests/t_d2_08.sv"
  `include "tests/t_d2_09.sv"
  `include "tests/t_d2_10.sv"
  `include "tests/t_d3_01.sv"
  `include "tests/t_d3_02.sv"
  `include "tests/t_d3_03.sv"
  `include "tests/t_d3_04.sv"
  `include "tests/t_d3_05.sv"
  `include "tests/t_d3_06.sv"
  `include "tests/t_d3_07.sv"
  `include "tests/t_d3_08.sv"
  `include "tests/t_d3_09.sv"
  `include "tests/t_d3_10.sv"
  `include "tests/t_d3_11.sv"
  `include "tests/t_d3_12.sv"
  `include "tests/t_d3_13.sv"
  `include "tests/t_d3_14.sv"
  `include "tests/t_d3_15.sv"
  `include "tests/t_d3_16.sv"
  `include "tests/t_d3_17.sv"
  `include "tests/t_d3_18.sv"
  `include "tests/t_d3_19.sv"
  `include "tests/t_d3_20.sv"
  `include "tests/t_d3_21.sv"
  `include "tests/t_d3_22.sv"
  `include "tests/t_d3_23.sv"
  `include "tests/t_d3_24.sv"
  `include "tests/t_d3_25.sv"
  `include "tests/t_d3_26.sv"
  `include "tests/t_d3_27.sv"
  `include "tests/t_d3_28.sv"
  `include "tests/t_d3_29.sv"
  `include "tests/t_d3_30.sv"
  `include "tests/t_d4_01.sv"
  `include "tests/t_d4_02.sv"
  `include "tests/t_d4_03.sv"
  `include "tests/t_d4_04.sv"
  `include "tests/t_d4_05.sv"
  `include "tests/t_d4_06.sv"
  `include "tests/t_d4_07.sv"
  `include "tests/t_d4_08.sv"
  `include "tests/t_d4_09.sv"
  `include "tests/t_d4_10.sv"
  `include "tests/t_d4_11.sv"
  `include "tests/t_d4_12.sv"
  `include "tests/t_d4_13.sv"
  `include "tests/t_d4_14.sv"
  `include "tests/t_d4_15.sv"
  `include "tests/t_d4_16.sv"
  `include "tests/t_d4_17.sv"
  `include "tests/t_d4_18.sv"
  `include "tests/t_d4_19.sv"
  `include "tests/t_d4_20.sv"
  `include "tests/t_d4_21.sv"
  `include "tests/t_d4_22.sv"
  `include "tests/t_d4_23.sv"
  `include "tests/t_d4_24.sv"
  `include "tests/t_d4_25.sv"
  `include "tests/t_d4_26.sv"
  `include "tests/t_d4_27.sv"
  `include "tests/t_d4_28.sv"
  `include "tests/t_d4_29.sv"
  `include "tests/t_d4_30.sv"
  `include "tests/t_d4_31.sv"
  `include "tests/t_d4_32.sv"
  `include "tests/t_d4_33.sv"
  `include "tests/t_d4_34.sv"
  `include "tests/t_d4_35.sv"
  `include "tests/t_d4_36.sv"
  `include "tests/t_d5_01.sv"
  `include "tests/t_d5_02.sv"
  `include "tests/t_d5_03.sv"
  `include "tests/t_d5_04.sv"
  `include "tests/t_d5_05.sv"
  `include "tests/t_d5_06.sv"
  `include "tests/t_d5_07.sv"
  `include "tests/t_d5_08.sv"
  `include "tests/t_d6_01.sv"
  `include "tests/t_d6_02.sv"
  `include "tests/t_d6_03.sv"
  `include "tests/t_d6_04.sv"
  `include "tests/t_d6_05.sv"
  `include "tests/t_d6_06.sv"
  `include "tests/t_d6_07.sv"
  `include "tests/t_d6_08.sv"
  `include "tests/t_d7_01.sv"
  `include "tests/t_d7_02.sv"
  `include "tests/t_d7_03.sv"
  `include "tests/t_d7_04.sv"

  task automatic run_test(input string name, output bit found);
    found = 1'b1;
    case (name)
      "P1.1": t_p1_1();
      "P1.2": t_p1_2();
      "P1.3": t_p1_3();
      "P2.1": t_p2_1();
      "P2.2": t_p2_2();
      "P2.3": t_p2_3();
      "P3.1": t_p3_1();
      "P3.2": t_p3_2();
      "P3.3": t_p3_3();
      "P3.4": t_p3_4();
      "P4.1": t_p4_1();
      "P4.2": t_p4_2();
      "P4.3": t_p4_3();
      "P4.4": t_p4_4();
      "P4.5": t_p4_5();
      "P5.1": t_p5_1();
      "P5.2": t_p5_2();
      "P6.1": t_p6_1();
      "P6.2": t_p6_2();
      "P7.1": t_p7_1();
      "D1.01": t_d1_01();
      "D1.02": t_d1_02();
      "D1.03": t_d1_03();
      "D1.04": t_d1_04();
      "D1.05": t_d1_05();
      "D1.06": t_d1_06();
      "D1.07": t_d1_07();
      "D1.08": t_d1_08();
      "D1.09": t_d1_09();
      "D1.10": t_d1_10();
      "D1.11": t_d1_11();
      "D1.12": t_d1_12();
      "D2.01": t_d2_01();
      "D2.02": t_d2_02();
      "D2.03": t_d2_03();
      "D2.04": t_d2_04();
      "D2.05": t_d2_05();
      "D2.06": t_d2_06();
      "D2.07": t_d2_07();
      "D2.08": t_d2_08();
      "D2.09": t_d2_09();
      "D2.10": t_d2_10();
      "D3.01": t_d3_01();
      "D3.02": t_d3_02();
      "D3.03": t_d3_03();
      "D3.04": t_d3_04();
      "D3.05": t_d3_05();
      "D3.06": t_d3_06();
      "D3.07": t_d3_07();
      "D3.08": t_d3_08();
      "D3.09": t_d3_09();
      "D3.10": t_d3_10();
      "D3.11": t_d3_11();
      "D3.12": t_d3_12();
      "D3.13": t_d3_13();
      "D3.14": t_d3_14();
      "D3.15": t_d3_15();
      "D3.16": t_d3_16();
      "D3.17": t_d3_17();
      "D3.18": t_d3_18();
      "D3.19": t_d3_19();
      "D3.20": t_d3_20();
      "D3.21": t_d3_21();
      "D3.22": t_d3_22();
      "D3.23": t_d3_23();
      "D3.24": t_d3_24();
      "D3.25": t_d3_25();
      "D3.26": t_d3_26();
      "D3.27": t_d3_27();
      "D3.28": t_d3_28();
      "D3.29": t_d3_29();
      "D3.30": t_d3_30();
      "D4.01": t_d4_01();
      "D4.02": t_d4_02();
      "D4.03": t_d4_03();
      "D4.04": t_d4_04();
      "D4.05": t_d4_05();
      "D4.06": t_d4_06();
      "D4.07": t_d4_07();
      "D4.08": t_d4_08();
      "D4.09": t_d4_09();
      "D4.10": t_d4_10();
      "D4.11": t_d4_11();
      "D4.12": t_d4_12();
      "D4.13": t_d4_13();
      "D4.14": t_d4_14();
      "D4.15": t_d4_15();
      "D4.16": t_d4_16();
      "D4.17": t_d4_17();
      "D4.18": t_d4_18();
      "D4.19": t_d4_19();
      "D4.20": t_d4_20();
      "D4.21": t_d4_21();
      "D4.22": t_d4_22();
      "D4.23": t_d4_23();
      "D4.24": t_d4_24();
      "D4.25": t_d4_25();
      "D4.26": t_d4_26();
      "D4.27": t_d4_27();
      "D4.28": t_d4_28();
      "D4.29": t_d4_29();
      "D4.30": t_d4_30();
      "D4.31": t_d4_31();
      "D4.32": t_d4_32();
      "D4.33": t_d4_33();
      "D4.34": t_d4_34();
      "D4.35": t_d4_35();
      "D4.36": t_d4_36();
      "D5.01": t_d5_01();
      "D5.02": t_d5_02();
      "D5.03": t_d5_03();
      "D5.04": t_d5_04();
      "D5.05": t_d5_05();
      "D5.06": t_d5_06();
      "D5.07": t_d5_07();
      "D5.08": t_d5_08();
      "D6.01": t_d6_01();
      "D6.02": t_d6_02();
      "D6.03": t_d6_03();
      "D6.04": t_d6_04();
      "D6.05": t_d6_05();
      "D6.06": t_d6_06();
      "D6.07": t_d6_07();
      "D6.08": t_d6_08();
      "D7.01": t_d7_01();
      "D7.02": t_d7_02();
      "D7.03": t_d7_03();
      "D7.04": t_d7_04();
      default: found = 1'b0;
    endcase
  endtask

  task automatic watchdog();
    real dt;
    forever begin
      dt = deadline_ns - $realtime;
      if (dt < 1.0) break;   // dưới 1 ns coi như tới hạn, tránh vòng #0 vô hạn khi sai số làm tròn (H5.07 trên stub)
      #(dt);
    end
    err($sformatf("watchdog: test không kết thúc sau %.0f ns", deadline_ns));
  endtask

  task automatic run(virtual apb_if va, virtual uart_if vu);
    string name;
    int s;
    int fd;
    bit found;
    if (!$value$plusargs("TEST=%s", name)) name = "P1.1";
    if (!$value$plusargs("SEED=%d", s)) s = 1;
    seed      = s;
    test_name = name;
    $timeformat(-9, 1, " ns", 12);
    $display("SEED %0d TEST %s", seed, name);
    fd = $fopen("sim.status", "w");
    if (fd != 0) begin
      $fdisplay(fd, "2");
      $fclose(fd);
    end
    process::self().srandom(seed);
    vapb  = va;
    vuart = vu;
    apb   = new(va);
    rm    = new();
    utx   = new(vu);
    urx   = new(vu);
    sb    = new();
    cov   = new();
    fork
      urx.run();
    join_none
    fork
      begin
        run_test(name, found);
        if (!found) err($sformatf("mã test không tồn tại: %s", name));
      end
      watchdog();
    join_any
    disable fork;
    report();
  endtask

endpackage
