// D6.05 — spec 7 (REQ-IRQ-02): irq là mức, giữ 1 tới khi điều kiện hết (không phải xung).
// Nội dung kiểm: IER = 0x2, nhận một khung; lấy mẫu irq mỗi 100 chu kỳ trong 5 000 chu kỳ: luôn 1; đọc RXDATA → 0.
// Tiêu chí đạt: 50 mẫu irq = 1; irq = 0 sau đọc.
task automatic t_d6_05();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  int bad = 0;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_IER, IER_RX_DONE);
  utx.send(8'hD2, c, b);
  wait_rx_done(2.0 * b, "D6.05", s);
  cyc(2);
  repeat (50) begin
    cyc(100);
    if (vuart.irq !== 1'b1) bad++;
  end
  check(bad == 0, $sformatf("irq giữ 1 trong 5 000 chu kỳ, %0d mẫu sai", bad));
  rd(ADDR_RXDATA, r);
  irq_chk(1'b0, "sau đọc RXDATA");
endtask
