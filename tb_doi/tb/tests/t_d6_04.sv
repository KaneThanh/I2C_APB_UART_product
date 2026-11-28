// D6.04 — spec 7 (REQ-IRQ-01): bảng chân lý irq với 8 giá trị IER ở 3 trạng thái: (a) rảnh; (b) rx_done = 1 có parity_err;
//   (c) tx_done = 0 (đang phát 2 400 baud) và rx_done = 1 không lỗi.
// Nội dung kiểm: mỗi trạng thái ghi IER = 0..7, kiểm irq = công thức spec mục 7 theo STAT đọc được.
// Tiêu chí đạt: 24 giá trị irq đúng.
task automatic t_d6_04();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(20_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  for (int v = 0; v < 8; v++) begin
    wr(ADDR_IER, v);
    irq_formula_chk("(a) rảnh");
  end
  utx.send(8'h5E, c, b, 1'b1);
  wait_rx_done(2.0 * b, "D6.04 (b)", s);
  for (int v = 0; v < 8; v++) begin
    wr(ADDR_IER, v);
    irq_formula_chk("(b) rx_done + parity_err");
  end
  rd(ADDR_RXDATA, r);
  wr(ADDR_IER, 0);
  uart_setup(c, BAUD_I2400);
  utx.send(8'h6F, c, bit_ns(2400));
  tx_char(8'h7A);
  for (int v = 0; v < 8; v++) begin
    wr(ADDR_IER, v);
    irq_formula_chk("(c) tx bận + rx_done");
  end
  rd_stat(s);
  check(s[ST_TX_DONE] === 1'b0 && s[ST_RX_DONE] === 1'b1, $sformatf("(c) trạng thái đúng, STAT = 0x%02h", s[7:0]));
  rd(ADDR_RXDATA, r);
  wait_tx_done(2.0 * frame_ns(c, bit_ns(2400)), "D6.04 (c)");
  drain_tx(frame_ns(c, bit_ns(2400)));
endtask
