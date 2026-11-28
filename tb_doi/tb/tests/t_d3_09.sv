// D3.09 — spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 460 800 baud. ASSUMPTION: dung sai ±1,0 % cộng lượng tử pclk.
// Nội dung kiểm: tx_sweep(8, 2).
// Tiêu chí đạt: 48 khung đúng.
task automatic t_d3_09();
  set_watchdog(48.0 * 3.0 * fr_of(cfg_of_index(23), 8) + 1.0e6);
  tb_start();
  tx_sweep(8, 2, "D3.09 460800");
endtask
