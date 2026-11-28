// D6.01 — spec 7 (REQ-IRQ-05, -06, -07): tx_done_ie: bật khi rảnh → irq = 1; start_tx → irq = 0; hết khung → irq = 1; bật sau start_tx
//   → irq = 0 tới hết khung rồi lên 1.
// Nội dung kiểm: 8N1 ở 115 200 baud, hai ký tự.
// Tiêu chí đạt: 6 giá trị irq đúng.
task automatic t_d6_01();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  real fr = frame_ns(c, b);
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_IER, IER_TX_DONE);
  irq_chk(1'b1, "tx_done_ie bật khi rảnh");
  cov.sample_irq(1);
  tx_char(8'h21);
  irq_chk(1'b0, "sau start_tx");
  wait_tx_done(3.0 * fr, "D6.01 khung 1");
  irq_chk(1'b1, "hết khung 1");
  wr(ADDR_IER, 32'h0);
  irq_chk(1'b0, "IER = 0");
  tx_char(8'h22);
  wr(ADDR_IER, IER_TX_DONE);
  irq_chk(1'b0, "bật tx_done_ie khi tx_done = 0");
  wait_tx_done(3.0 * fr, "D6.01 khung 2");
  irq_chk(1'b1, "hết khung 2");
  drain_tx(fr);
endtask
