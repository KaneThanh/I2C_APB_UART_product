// D3.10 — spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 921 600 baud. ASSUMPTION: dung sai ±1,0 % cộng lượng tử pclk.
// Nội dung kiểm: tx_sweep(9, 2).
// Tiêu chí đạt: 48 khung đúng.
task automatic t_d3_10();
  set_watchdog(48.0 * 3.0 * fr_of(cfg_of_index(23), 9) + 1.0e6);
  tb_start();
  tx_sweep(9, 2, "D3.10 921600");
endtask
