// D3.20 — spec 4.2, REQ-TX-10: tx_dis = 1 thì start_tx không tạo khung, tx = 1, pslverr = 0; tx_dis = 0 phát bình thường.
// Nội dung kiểm: CFG = 0x23, start_tx 0x5A: tx giữ 1 trong 2 khung, không khung; ASSUMPTION (Q2): tx_done ghi INFO, không kiểm;
//   CFG = 0x03, start_tx 0x5A: khung đúng.
// Tiêu chí đạt: không khung khi tx_dis = 1; một khung đúng khi tx_dis = 0.
task automatic t_d3_20();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  real fr = frame_ns(c, b);
  logic [31:0] s;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(mk_cfg(8, 0, 0, 0, 1), BAUD_I115200);
  rd_chk(ADDR_STAT, 32'h11, "STAT.tx_dis = 1");
  tx_char(8'h5A);
  hold_tx_high(2.0 * fr, "D3.20 tx_dis = 1");
  check(urx.pending() == 0, "không khung khi tx_dis = 1");
  rd_stat(s);
  info($sformatf("D3.20: tx_done = %b sau start_tx khi tx_dis = 1 (Q2, không kiểm)", s[ST_TX_DONE]));
  uart_setup(c, BAUD_I115200);
  tx_and_check(8'h5A, c, b, "D3.20 tx_dis = 0");
endtask
