// D6.03 — spec 7: err_ie với từng nguồn parity_err, frame_err, overrun; khung đúng không làm irq lên khi chỉ bật err_ie.
// Nội dung kiểm: IER = 0x4, 8E1 ở 115 200 baud: khung đúng → irq = 0; sai parity → 1; đọc RXDATA → 0; sai stop → 1; đọc → 0;
//   hai khung không đọc → overrun → 1; đọc → 0.
// Tiêu chí đạt: 7 giá trị irq đúng.
task automatic t_d6_03();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_IER, IER_ERR);
  utx.send(8'h10, c, b);
  wait_rx_done(2.0 * b, "D6.03 khung đúng", s);
  irq_chk(1'b0, "khung đúng, chỉ err_ie");
  rd(ADDR_RXDATA, r);
  utx.send(8'h20, c, b, 1'b1);
  wait_rx_done(2.0 * b, "D6.03 parity", s);
  irq_chk(1'b1, "parity_err");
  cov.sample_irq(3);
  rd(ADDR_RXDATA, r);
  irq_chk(1'b0, "sau đọc RXDATA (parity)");
  utx.send(8'h30, c, b, 1'b0, 1'b1);
  #(b);
  wait_rx_done(2.0 * b, "D6.03 stop", s);
  irq_chk(1'b1, "frame_err");
  rd(ADDR_RXDATA, r);
  irq_chk(1'b0, "sau đọc RXDATA (frame)");
  #(b);
  utx.send(8'h40, c, b);
  utx.send(8'h50, c, b);
  #(b);
  irq_chk(1'b1, "overrun");
  rd(ADDR_RXDATA, r);
  irq_chk(1'b0, "sau đọc RXDATA (overrun)");
endtask
