// D2.07 — spec 5.2 E4 (SI-02): ghi BAUD khi tx_done = 0 hoặc rx_busy = 1; E4 khi pstrb[0] = 1 hoặc pstrb[1] = 1.
// Nội dung kiểm: như D2.06 cho BAUD, 16 giá trị pstrb mỗi phần; div_int của dữ liệu ≠ 0.
// Tiêu chí đạt: pslverr đúng; BAUD đọc lại giữ 0x128B; khung phát và khung nhận đúng.
task automatic t_d2_07();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s, r, w;
  rx_frame_t f;
  bit ok;
  set_watchdog(10.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'hE7);
  rd_stat(s);
  for (int k = 0; k < 16; k++) begin
    w = $urandom;
    w[11:8] = 4'h1;
    wr_pred(ADDR_BAUD, w, 4'(k));
    rd_chk(ADDR_BAUD, rm.exp_read(ADDR_BAUD), $sformatf("BAUD khi tx bận, pstrb=%04b", 4'(k)));
  end
  wait_tx_done(2.0 * fr, "D2.07 (1)");
  get_frame(fr, "D2.07 (1)", ok, f);
  if (ok) check_frame(f, 8'hE7, c, b, "D2.07 (1)");
  fork
    utx.send(8'h19, c, b);
    begin
      wait_stat(ST_RX_BUSY, 1'b1, fr, ok, s);
      check(ok, "rx_busy = 1 khi đang nhận");
      for (int k = 0; k < 16; k++) begin
        w = $urandom;
        w[11:8] = 4'h1;
        wr_pred(ADDR_BAUD, w, 4'(k));
        rd_chk(ADDR_BAUD, rm.exp_read(ADDR_BAUD), $sformatf("BAUD khi rx bận, pstrb=%04b", 4'(k)));
      end
    end
  join
  wait_rx_done(fr, "D2.07 (2)", s);
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h19, "D2.07 (2) RXDATA");
endtask
