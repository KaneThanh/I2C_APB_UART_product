// D6.02 — spec 7 (REQ-IRQ-04): rx_done_ie: irq = 1 khi nhận xong, về 0 sau khi đọc RXDATA; 3 khung.
// Nội dung kiểm: IER = 0x2; trước khung irq = 0; sau rx_done irq = 1; đọc RXDATA → irq = 0 trong 2 chu kỳ.
// Tiêu chí đạt: 9 giá trị irq đúng.
task automatic t_d6_02();
  frame_cfg_t c = mk_cfg(7, 1, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_IER, IER_RX_DONE);
  for (int i = 0; i < 3; i++) begin
    irq_chk(1'b0, $sformatf("#%0d trước khung", i));
    utx.send(8'($urandom), c, b);
    wait_rx_done(2.0 * b, $sformatf("D6.02 #%0d", i), s);
    irq_chk(1'b1, $sformatf("#%0d rx_done = 1", i));
    cov.sample_irq(2);
    rd(ADDR_RXDATA, r);
    irq_chk(1'b0, $sformatf("#%0d sau đọc RXDATA", i));
  end
endtask
