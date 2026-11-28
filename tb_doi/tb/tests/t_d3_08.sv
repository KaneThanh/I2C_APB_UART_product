// D3.08 — spec 4.3 (tốc độ cộng điểm): bộ phát 24 dạng khung ở 230 400 baud. ASSUMPTION: cùng dung sai ±1,0 % như 7 tốc độ bắt buộc.
// Nội dung kiểm: tx_sweep(7, 2).
// Tiêu chí đạt: 48 khung đúng.
task automatic t_d3_08();
  set_watchdog(48.0 * 3.0 * fr_of(cfg_of_index(23), 7) + 1.0e6);
  tb_start();
  tx_sweep(7, 2, "D3.08 230400");
endtask
