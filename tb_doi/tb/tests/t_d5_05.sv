// D5.05 — spec 6.4 (REQ-FC-01, REQ-FC-03): rts_n = rx_dis | rx_done với đủ 4 tổ hợp.
// Nội dung kiểm: (rx_dis, rx_done) = (0,0) → 0; (1,0) → 1; nhận một khung khi rx_dis = 0 → (0,1) → 1; ASSUMPTION: không đổi
//   rx_dis khi rx_done = 1 vì CFG không bị E4 (rx_busy = 0), đặt rx_dis = 1 → (1,1) → 1; đọc RXDATA → (1,0) → 1; rx_dis = 0 → 0.
// Tiêu chí đạt: 6 giá trị rts_n đúng.
task automatic t_d5_05();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  cyc(2);
  check(vuart.rts_n === 1'b0, "(0,0) rts_n = 0");
  wr(ADDR_CFG, 32'h43);
  cyc(2);
  check(vuart.rts_n === 1'b1, "(1,0) rts_n = 1");
  wr(ADDR_CFG, 32'h03);
  utx.send(8'h77, c, b);
  wait_rx_done(2.0 * b, "D5.05", s);
  cyc(2);
  check(vuart.rts_n === 1'b1, "(0,1) rts_n = 1");
  wr(ADDR_CFG, 32'h43);
  cyc(2);
  check(vuart.rts_n === 1'b1, "(1,1) rts_n = 1");
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h77, "RXDATA");
  cyc(2);
  check(vuart.rts_n === 1'b1, "(1,0) sau đọc RXDATA rts_n = 1");
  wr(ADDR_CFG, 32'h03);
  cyc(2);
  check(vuart.rts_n === 1'b0, "(0,0) rts_n = 0");
endtask
