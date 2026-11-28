// D2.06 — spec 5.2 E4: ghi CFG với 16 giá trị pstrb khi tx_done = 0 và khi rx_busy = 1; E4 chỉ khi pstrb[0] = 1.
// Nội dung kiểm: (1) đang phát ở 2 400 baud; (2) đang nhận ở 2 400 baud (đọc STAT tới rx_busy = 1); ghi CFG dữ liệu ngẫu nhiên.
// Tiêu chí đạt: pslverr = pstrb[0]; CFG đọc lại giữ giá trị cũ; khung phát và khung nhận đúng.
task automatic t_d2_06();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s, r;
  rx_frame_t f;
  bit ok;
  set_watchdog(10.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'h6E);
  rd_stat(s);
  for (int k = 0; k < 16; k++) begin
    wr_pred(ADDR_CFG, $urandom, 4'(k));
    rd_chk(ADDR_CFG, rm.exp_read(ADDR_CFG), $sformatf("CFG khi tx bận, pstrb=%04b", 4'(k)));
  end
  wait_tx_done(2.0 * fr, "D2.06 (1)");
  get_frame(fr, "D2.06 (1)", ok, f);
  if (ok) check_frame(f, 8'h6E, c, b, "D2.06 (1)");
  fork
    utx.send(8'h91, c, b);
    begin
      wait_stat(ST_RX_BUSY, 1'b1, fr, ok, s);
      check(ok, "rx_busy = 1 khi đang nhận");
      for (int k = 0; k < 16; k++) begin
        wr_pred(ADDR_CFG, $urandom, 4'(k));
        rd_chk(ADDR_CFG, rm.exp_read(ADDR_CFG), $sformatf("CFG khi rx bận, pstrb=%04b", 4'(k)));
      end
    end
  join
  wait_rx_done(fr, "D2.06 (2)", s);
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h91, "D2.06 (2) RXDATA");
endtask
