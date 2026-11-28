// D7.03 — spec 1, 6.2: song công 500 ký tự mỗi chiều ở 115 200 baud 7O1, 10 % khung nhận bị tiêm lỗi parity hoặc stop.
// Nội dung kiểm: duplex_batch(7O1, 115 200, 500, 10); Scoreboard kiểm cờ từng khung.
// Tiêu chí đạt: 1 000 khung đúng dữ liệu và cờ.
task automatic t_d7_03();
  set_watchdog(500.0 * 8.0 * fr_of(mk_cfg(7, 0, 1, 0), 6) + 1.0e6);
  tb_start();
  duplex_batch(mk_cfg(7, 0, 1, 0), 6, 500, 10, "D7.03");
endtask
