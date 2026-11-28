// D2.02 — spec 5.2 E1, E2 (SI-20): lỗi địa chỉ và ghi thanh ghi chỉ đọc vẫn báo khi pstrb = 0000.
// Nội dung kiểm: ghi pstrb = 0000 tới 0x01C, 0x002, 0x400 (E1) và RXDATA, STAT (E2); ghi pstrb = 0000 tới TXDATA, CFG, CTRL,
//   BAUD, IER không lỗi và không đổi giá trị.
// Tiêu chí đạt: pslverr đúng từng giao dịch; thanh ghi không đổi.
task automatic t_d2_02();
  logic [11:0] e1a [3] = '{12'h01C, 12'h002, 12'h400};
  set_watchdog(500_000.0);
  tb_start();
  wr(ADDR_TXDATA, 32'hA5);
  wr(ADDR_CFG,    32'h1D);
  wr(ADDR_IER,    32'h2);
  foreach (e1a[i]) begin
    wr(e1a[i], 32'hFFFF_FFFF, 4'h0, 1'b1);
    cov.sample_err(E1);
  end
  wr(ADDR_RXDATA, 32'hFFFF_FFFF, 4'h0, 1'b1);
  wr(ADDR_STAT,   32'hFFFF_FFFF, 4'h0, 1'b1);
  cov.sample_err(E2);
  foreach (REG_ADDR[r])
    if (REG_ADDR[r] != ADDR_RXDATA && REG_ADDR[r] != ADDR_STAT)
      wr(REG_ADDR[r], 32'hFFFF_FFFF, 4'h0, 1'b0);
  check_model_regs("sau ghi pstrb = 0000");
endtask
