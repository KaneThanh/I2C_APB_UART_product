// D4.24 — spec 4.3, 6.2 (tốc độ cộng điểm): bộ thu 24 dạng khung ở 230 400 baud, δ = 0. ASSUMPTION: tốc độ cộng điểm.
// Nội dung kiểm: rx_sweep(7, 0, 1).
// Tiêu chí đạt: 24 khung đúng.
task automatic t_d4_24();
  set_watchdog(24.0 * 3.0 * fr_of(cfg_of_index(23), 7) + 1.0e6);
  tb_start();
  rx_sweep(7, 0.0, 1, "D4.24 230400 δ=0");
endtask
