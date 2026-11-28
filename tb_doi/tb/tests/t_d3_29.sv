// D3.29 — spec 6.3: thời điểm tx_done với 5E1 ở 19 200 baud và 6O2 ở 38 400 baud.
// Nội dung kiểm: tx_done_timing cho 2 cấu hình × 2 ký tự.
// Tiêu chí đạt: 4 khung đúng, thời điểm đúng.
task automatic t_d3_29();
  set_watchdog(4_000_000.0);
  tb_start();
  tx_done_timing(mk_cfg(5, 0, 1, 1), 3, 8'h1A, "D3.29 5E1 19200 #0");
  tx_done_timing(mk_cfg(5, 0, 1, 1), 3, 8'h05, "D3.29 5E1 19200 #1");
  tx_done_timing(mk_cfg(6, 1, 1, 0), 4, 8'h3F, "D3.29 6O2 38400 #0");
  tx_done_timing(mk_cfg(6, 1, 1, 0), 4, 8'h20, "D3.29 6O2 38400 #1");
endtask
