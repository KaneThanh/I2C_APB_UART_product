// D2.05 — spec 5.2 E3, REQ-ERR-12: ghi CTRL.start_tx khi tx_done = 0, cả lúc đang phát và lúc chờ cts_n.
// Nội dung kiểm: (1) đang phát 0x81 ở 2 400: start_tx với pstrb 0001, 1111 → E3; pwdata[0] = 1 với pstrb 1110 → không lỗi; ghi 0 → không
//   lỗi. (2) cts_n = 1, start_tx 0x18: start_tx lần nữa → E3. Mỗi phần đúng một khung.
// Tiêu chí đạt: pslverr đúng; hai khung 0x81, 0x18, không khung thừa.
task automatic t_d2_05();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s;
  rx_frame_t f;
  bit ok;
  set_watchdog(12.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'h81);
  rd_stat(s);
  wr(ADDR_CTRL, CTRL_START_TX, 4'b0001, 1'b1);
  wr(ADDR_CTRL, CTRL_START_TX, 4'b1111, 1'b1);
  cov.sample_err(E3);
  wr(ADDR_CTRL, CTRL_START_TX, 4'b1110, 1'b0);
  wr(ADDR_CTRL, 32'h0, 4'b1111, 1'b0);
  wait_tx_done(2.0 * fr, "D2.05 (1)");
  get_frame(fr, "D2.05 (1)", ok, f);
  if (ok) check_frame(f, 8'h81, c, b, "D2.05 (1)");
  utx.set_cts_n(1'b1);
  tx_char(8'h18);
  #(fr);
  rd_stat(s);
  check(s[ST_TX_DONE] === 1'b0, "tx_done = 0 khi chờ cts_n");
  wr(ADDR_CTRL, CTRL_START_TX, 4'hF, 1'b1);
  utx.set_cts_n(1'b0);
  wait_tx_done(2.0 * fr, "D2.05 (2)");
  get_frame(fr, "D2.05 (2)", ok, f);
  if (ok) check_frame(f, 8'h18, c, b, "D2.05 (2)");
  #(fr);
  check(urx.pending() == 0, $sformatf("không khung thừa, thừa %0d", urx.pending()));
endtask
