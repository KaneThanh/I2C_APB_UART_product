// D7.02 — spec 1, 6: song công 1 000 ký tự mỗi chiều ở 57 600 baud 8E2.
// Nội dung kiểm: duplex_batch(8E2, 57 600, 1 000, 0).
// Tiêu chí đạt: 2 000 khung đúng.
task automatic t_d7_02();
  set_watchdog(1000.0 * 8.0 * fr_of(mk_cfg(8, 1, 1, 1), 5) + 1.0e6);
  tb_start();
  duplex_batch(mk_cfg(8, 1, 1, 1), 5, 1000, 0, "D7.02");
  cov.sample_frame(mk_cfg(8, 1, 1, 1), 5);
endtask
