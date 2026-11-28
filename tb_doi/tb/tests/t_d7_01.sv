// D7.01 — spec 1, 6: song công 1 000 ký tự mỗi chiều ở 115 200 baud 8N1, cts_n ngẫu nhiên, bên ngoài tuân rts_n.
// Nội dung kiểm: duplex_batch(8N1, 115 200, 1 000, 0).
// Tiêu chí đạt: 2 000 khung đúng, không cờ lỗi, không overrun.
task automatic t_d7_01();
  set_watchdog(1000.0 * 8.0 * fr_of(mk_cfg(8), 6) + 1.0e6);
  tb_start();
  duplex_batch(mk_cfg(8), 6, 1000, 0, "D7.01");
  cov.sample_frame(mk_cfg(8), 6);
endtask
