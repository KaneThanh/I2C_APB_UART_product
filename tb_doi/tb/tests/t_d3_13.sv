// D3.13 — spec 6.3: thời điểm tx_done với 7O1 ở 9 600 baud.
// Nội dung kiểm: tx_done_timing với 0x7F, 0x2A.
// Tiêu chí đạt: 2 khung đúng, thời điểm đúng.
task automatic t_d3_13();
  frame_cfg_t c = mk_cfg(7, 0, 1, 0);
  set_watchdog(6.0 * fr_of(c, 2) + 1.0e6);
  tb_start();
  tx_done_timing(c, 2, 8'h7F, "D3.13 7O1 #0");
  tx_done_timing(c, 2, 8'h2A, "D3.13 7O1 #1");
endtask
