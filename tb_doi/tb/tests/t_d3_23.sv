// D3.23 — spec 6.1: đủ 256 giá trị dữ liệu với 8E1 ở 115 200 baud.
// Nội dung kiểm: tx_and_check v = 0..255.
// Tiêu chí đạt: 256 khung đúng.
task automatic t_d3_23();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(256.0 * 3.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I115200);
  for (int v = 0; v < 256; v++) tx_and_check(8'(v), c, b, $sformatf("D3.23 v=0x%02h", v));
endtask
