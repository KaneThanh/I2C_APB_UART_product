// D4.34 — spec 4.1, REQ-RX-10 (ASSUMPTION: quyết định nhóm 11/11): đọc RXDATA khi rx_done = 0 không lỗi, trả byte nhận gần nhất,
//   không ảnh hưởng khung đang nhận.
// Nội dung kiểm: sau reset đọc RXDATA = 0; nhận 0xA5, đọc (xoá cờ), đọc lại = 0xA5, STAT không cờ; bắt đầu nhận 0x3C, đọc RXDATA
//   giữa khung = 0xA5; khung 0x3C vẫn nhận đúng.
// Tiêu chí đạt: các giá trị đúng; pslverr = 0.
task automatic t_d4_34();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  rd_chk(ADDR_RXDATA, 32'h0, "RXDATA sau reset");
  rx_and_check(8'hA5, c, b, "D4.34 khung 1");
  rd_chk(ADDR_RXDATA, 32'hA5, "RXDATA đọc lại khi rx_done = 0");
  rd_chk(ADDR_STAT, STAT_RESET, "STAT không cờ");
  fork
    utx.send(8'h3C, c, b);
    begin
      #(5.0 * b);
      rd_chk(ADDR_RXDATA, 32'hA5, "RXDATA giữa khung 2");
    end
  join
  wait_rx_done(2.0 * b, "D4.34 khung 2", s);
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h3C, "D4.34 RXDATA khung 2");
endtask
