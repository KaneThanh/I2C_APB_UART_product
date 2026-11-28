// D3.19 — spec 5.2, REQ-ERR-12: khi đang chờ cts_n (tx_done = 0), E3 và E4 vẫn áp dụng; khung chờ không đổi.
// Nội dung kiểm: cts_n = 1, phát 0x5C ở 115 200 8N1; ghi TXDATA → E3, CFG lane 0 → E4, BAUD lane 0 → E4, IER = 1 → không lỗi;
//   đọc TXDATA, CFG, BAUD không đổi; cts_n = 0: khung 0x5C.
// Tiêu chí đạt: pslverr đúng; một khung 0x5C.
task automatic t_d3_19();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  real fr = frame_ns(c, b);
  logic [31:0] s;
  rx_frame_t f;
  bit ok;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  utx.set_cts_n(1'b1);
  tx_char(8'h5C);
  #(fr);
  rd_stat(s);
  wr_pred(ADDR_TXDATA, 32'h11);
  wr_pred(ADDR_CFG, 32'h1B);
  wr_pred(ADDR_BAUD, 32'h8145);
  wr_pred(ADDR_IER, 32'h1);
  check_model_regs("D3.19 khi chờ cts_n");
  utx.set_cts_n(1'b0);
  wait_tx_done(3.0 * fr, "D3.19");
  get_frame(fr, "D3.19", ok, f);
  if (ok) check_frame(f, 8'h5C, c, b, "D3.19 khung");
endtask
