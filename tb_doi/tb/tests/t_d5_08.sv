// D5.08 — spec 6.2: đọc RXDATA khi khung thứ hai đang nhận (rx_busy = 1) thì không overrun; khung thứ hai nhận đúng.
// Nội dung kiểm: 8N1 ở 9 600 baud, khung 1 không đọc, khung 2 bắt đầu; ở bit 4 của khung 2 đọc RXDATA = khung 1; sau khung 2
//   STAT rx_done = 1, overrun = 0, RXDATA = khung 2.
// Tiêu chí đạt: dữ liệu đúng, overrun = 0.
task automatic t_d5_08();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  logic [31:0] s, r;
  set_watchdog(4.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I9600);
  utx.send(8'h31, c, b);
  fork
    utx.send(8'h32, c, b);
    begin
      #(4.0 * b);
      rd(ADDR_RXDATA, r);
      check_eq(r, 32'h31, "RXDATA khung 1 đọc giữa khung 2");
    end
  join
  wait_rx_done(2.0 * b, "D5.08", s);
  check(s[ST_OVERRUN] === 1'b0, $sformatf("overrun = 0, STAT = 0x%02h", s[7:0]));
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h32, "RXDATA khung 2");
endtask
