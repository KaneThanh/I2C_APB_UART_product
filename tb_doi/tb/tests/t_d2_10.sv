// D2.10 — spec 5.2: 150 giao dịch ngẫu nhiên trong lúc TX đang phát ở 2 400 baud (E3, E4 theo tx_done = 0).
// Nội dung kiểm: đọc STAT để mô hình biết tx_done = 0, chạy random_xfers(150); sau tx_done đọc lại thanh ghi.
// Tiêu chí đạt: mọi pslverr, prdata đúng dự đoán; đúng một khung trên tx.
task automatic t_d2_10();
  frame_cfg_t c = mk_cfg(7, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s;
  rx_frame_t f;
  bit ok;
  set_watchdog(6.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'h2D);
  rd_stat(s);
  check(s[ST_TX_DONE] === 1'b0, "tx_done = 0 sau start_tx");
  random_xfers(150, "D2.10");
  wait_tx_done(2.0 * fr, "D2.10");
  check_model_regs("D2.10 sau khung");
  get_frame(fr, "D2.10", ok, f);
  if (ok) check_frame(f, 8'h2D, c, b, "D2.10 khung");
endtask
