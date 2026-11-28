// D4.11 — spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 19 200 baud, bên phát lệch δ = 0.
// Nội dung kiểm: rx_sweep(3, +0.00, 2): mỗi dạng 2 khung liền nhau dữ liệu ngẫu nhiên; Scoreboard kiểm RXDATA và cờ.
// Tiêu chí đạt: 48 khung đúng dữ liệu, không cờ lỗi, không overrun.
task automatic t_d4_11();
  set_watchdog(24.0 * 2.0 * 3.0 * fr_of(cfg_of_index(23), 3) + 1.0e6);
  tb_start();
  rx_sweep(3, 0.00, 2, "D4.11 19200 δ=+0.00");
endtask
