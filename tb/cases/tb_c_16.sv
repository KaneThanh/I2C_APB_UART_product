// C-16: đo giới hạn lệch baud của bộ thu (spec 9.2, REQ-RX-11, REQ-RX-12)
module tb_c_16;
  timeunit 1ns;
  timeprecision 1ps;
  apb_env #(.TIMEOUT_MS(2000)) env();
  localparam logic [15:0] BAUD [4] = '{16'h900d, 16'hd006, 16'h6003, 16'hb001};
  localparam int RATE [4] = '{115200, 230400, 460800, 921600};
  localparam logic [7:0] FIXED [4] = '{8'h00, 8'hff, 8'h55, 8'h01};
  logic [7:0] rnd;  // byte ngẫu nhiên theo seed, giữ nguyên khi dò một dạng khung để kết quả lặp lại được

  realtime max_gap;  // khoảng nghỉ lớn nhất giữa hai khung của điểm vừa đo

  function automatic real c16_theory(int n);
    return (0.5 - 1.0 / 16.0) / (n - 0.5) * 100.0;
  endfunction

  function automatic realtime c16_dut_bit_ns(logic [15:0] baud);
    return (16 * baud[11:0] + baud[15:12]) * env.CLK_NS;
  endfunction

  // Ở giới hạn, mẫu lệch sang bit kế: phải có byte cố định cho bit ngay trước stop bằng 0 thì lỗi mới lộ
  function automatic bit c16_fixed_covers(logic [4:0] cfg);
    logic [11:0] frame;
    foreach (FIXED[i]) begin
      frame = env.frame_bits(FIXED[i], cfg);
      if (frame[5 + int'(cfg[1:0]) + int'(cfg[3])] === 1'b0) return 1;
    end
    return 0;
  endfunction

  // Một điểm delta: 5 khung, so sánh không qua check() vì vượt giới hạn là kết quả mong đợi.
  // b2b = 0: nghỉ 2 bit sau mỗi khung. b2b = 1: khung phát liền nhau, đọc song song; thêm 1 khung đuôi
  // không kiểm (byte ~rnd) để stop bit của khung thứ 5 cũng có start bit theo sau.
  task automatic c16_point(logic [15:0] baud, logic [4:0] cfg, real delta_pct, bit b2b,
                           output bit ok, output string why);
    realtime bit_ns, deadline;
    logic [7:0] data [6];
    logic [31:0] stat, rxd;
    bit_ns = c16_dut_bit_ns(baud) / (1.0 + delta_pct / 100.0);
    data = '{FIXED[0], FIXED[1], FIXED[2], FIXED[3], rnd, ~rnd};
    ok = 1;
    why = "";
    max_gap = 0;
    env.reset();
    env.wr('h014, {16'h0, baud}, 4'h3);
    env.wr('h008, {27'h0, cfg});
    if (b2b)
      fork
        begin
          realtime sent_at;
          foreach (data[i]) begin
            if (i > 0 && $realtime - sent_at > max_gap) max_gap = $realtime - sent_at;
            env.send_rx(data[i], cfg, bit_ns);
            sent_at = $realtime;
          end
        end
      join_none
    for (int i = 0; i < 5 && ok; i++) begin
      if (!b2b) begin
        env.send_rx(data[i], cfg, bit_ns);
        #(2.0 * bit_ns);
      end
      deadline = $realtime + 2.0 * env.frame_size(cfg) * bit_ns + 10_000.0;
      do env.transfer(0, 'h010, 0, 0, 0, stat);
      while (stat[1] !== 1'b1 && $realtime < deadline);
      env.transfer(0, 'h004, 0, 0, 0, rxd);
      if (stat[1] !== 1'b1 || rxd[7:0] !== env.masked_byte(data[i], cfg) ||
          stat[2] !== 1'b0 || stat[6] !== 1'b0 || stat[7] !== 1'b0) begin
        ok = 0;
        why = $sformatf("data=%02h STAT=%02h RXDATA=%02h", data[i], stat[7:0], rxd[7:0]);
      end
    end
    if (b2b) begin
      disable fork;  // khung đuôi (hoặc phần còn lại khi đã sai) bị cắt; env.reset() ở điểm sau dọn DUT
      env.rx = 1;
    end
  endtask

  // delta lớn nhất còn nhận đúng theo một chiều (sign = +1 bên phát nhanh, -1 chậm), bước 0,05 %
  task automatic c16_limit(logic [15:0] baud, logic [4:0] cfg, real sign, bit b2b, output real lim_pct);
    real lo, hi, mid;
    bit ok;
    string why;
    c16_point(baud, cfg, sign * 8.0, b2b, ok, why);
    if (ok) begin
      lim_pct = 8.0;
      return;
    end
    c16_point(baud, cfg, sign * 2.0, b2b, ok, why);
    lo = ok ? 2.0 : 0.0;
    hi = ok ? 8.0 : 2.0;
    while (hi - lo > 0.05) begin
      mid = (lo + hi) / 2.0;
      c16_point(baud, cfg, sign * mid, b2b, ok, why);
      if (ok) lo = mid;
      else hi = mid;
    end
    lim_pct = lo;
    c16_point(baud, cfg, sign * lo, b2b, ok, why);
    if (!ok) $display("INFO C16 không đơn điệu cfg=%02h delta=%.2f: %s", cfg, sign * lo, why);
  endtask

  // Kiểm một mức lệch cả hai chiều; ghi CG-10 khi đạt
  task automatic c16_both(logic [15:0] baud, logic [4:0] cfg, int pct, output bit ok, output string why);
    bit one;
    string w;
    ok = 1;
    why = "";
    for (int sg = 0; sg < 2; sg++) begin
      c16_point(baud, cfg, sg ? -real'(pct) : real'(pct), 0, one, w);
      if (one) env.cg10.sample(sg ? -pct : pct, env.frame_size(cfg));
      else begin
        ok = 0;
        why = {why, $sformatf(" delta=%s%0d%% %s", sg ? "-" : "+", pct, w)};
      end
    end
  endtask

  initial begin
    logic [4:0] cfg;
    bit ok2, ok3;
    real lim_pos, lim_neg, b2b_pos, b2b_neg;
    string why, fmt;
    env.check(c16_theory(12) > 3.79 && c16_theory(12) < 3.81, "ly thuyet n=12");
    env.check(c16_theory(7) > 6.72 && c16_theory(7) < 6.74, "ly thuyet n=7");
    env.check(c16_dut_bit_ns(16'h900d) == 8680.0, "bit DUT 115200");
    for (int n = 0; n < 4; n++)
      for (int p = 0; p < 3; p++)
        env.check(c16_fixed_covers({p == 2, p != 0, 1'b0, n[1:0]}),
                  $sformatf("byte co dinh khong co bit 0 truoc stop: %0d bit du lieu, parity %0d", 5 + n, p));
    rnd = 8'h3c;
    c16_point(16'h900d, 5'b11111, 2.0, 1, ok2, why);  // 8E2
    env.check(ok2 && max_gap == 0, $sformatf("che do lien nhau con nghi %0.0f ns %s", max_gap, why));
    foreach (BAUD[b])
      for (int n = 0; n < 4; n++)
        for (int p = 0; p < 3; p++)
          for (int s = 0; s < 2; s++) begin
            cfg = {p == 2, p != 0, s[0], n[1:0]};
            rnd = 8'($urandom);
            fmt = $sformatf("%0d%s%0d", 5 + n, p == 0 ? "N" : (p == 1 ? "O" : "E"), 1 + s);
            c16_both(BAUD[b], cfg, 2, ok2, why);
            // ±2 % bắt buộc ở 115200 (REQ-RX-11); tốc độ cộng điểm chỉ ghi nhận
            if (b == 0) env.check(ok2, {"C-16 ", fmt, why});
            else if (!ok2) $display("INFO C16 baud=%0d fmt=%s không đạt 2%%:%s", RATE[b], fmt, why);
            c16_both(BAUD[b], cfg, 3, ok3, why);
            c16_limit(BAUD[b], cfg, 1.0, 0, lim_pos);
            c16_limit(BAUD[b], cfg, -1.0, 0, lim_neg);
            c16_limit(BAUD[b], cfg, 1.0, 1, b2b_pos);
            c16_limit(BAUD[b], cfg, -1.0, 1, b2b_neg);
            // chạy lại ±2 % sau khi dò vượt giới hạn
            c16_both(BAUD[b], cfg, 2, ok2, why);
            if (b == 0) env.check(ok2, {"C-16 sau khi do ", fmt, why});
            $display("INFO C16 baud=%0d fmt=%s n=%0d lim+=%.2f lim-=%.2f ly_thuyet=%.2f pm3=%s lien+=%.2f lien-=%.2f",
                     RATE[b], fmt, env.frame_size(cfg), lim_pos, lim_neg,
                     c16_theory(env.frame_size(cfg)), ok3 ? "PASS" : "FAIL", b2b_pos, b2b_neg);
          end
    $display("PASS C-16");
    $finish;
  end
endmodule
