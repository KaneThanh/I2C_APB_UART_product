// D3.11 — spec 6.3 (REQ-TX-05, REQ-TX-06): thời điểm tx_done với 5N1 ở 115 200 baud.
// Nội dung kiểm: tx_done_timing: tx_done = 0 ở lệnh đọc liền sau start_tx; tx_done = 1 trong [t_end − 2T, t_end + 6T]; 3 ký tự.
// Tiêu chí đạt: 3 khung đúng, thời điểm đúng.
task automatic t_d3_11();
  set_watchdog(2_000_000.0);
  tb_start();
  tx_done_timing(mk_cfg(5), 6, 8'h00, "D3.11 5N1 #0");
  tx_done_timing(mk_cfg(5), 6, 8'h1F, "D3.11 5N1 #1");
  tx_done_timing(mk_cfg(5), 6, 8'h15, "D3.11 5N1 #2");
endtask
