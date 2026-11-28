// D3.12 — spec 6.3: thời điểm tx_done với 8E2 ở 115 200 baud.
// Nội dung kiểm: tx_done_timing với 0xFF, 0x00, 0xA5.
// Tiêu chí đạt: 3 khung đúng, thời điểm đúng.
task automatic t_d3_12();
  frame_cfg_t c = mk_cfg(8, 1, 1, 1);
  set_watchdog(2_000_000.0);
  tb_start();
  tx_done_timing(c, 6, 8'hFF, "D3.12 8E2 #0");
  tx_done_timing(c, 6, 8'h00, "D3.12 8E2 #1");
  tx_done_timing(c, 6, 8'hA5, "D3.12 8E2 #2");
endtask
