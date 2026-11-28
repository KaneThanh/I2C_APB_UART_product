// D4.19 — spec 6.2 (REQ-RX-01, REQ-RX-11, REQ-RX-13): bộ thu 24 dạng khung ở 115 200 baud, bên phát lệch δ = −2,0 %.
// Nội dung kiểm: rx_sweep(6, -0.02, 2): mỗi dạng 2 khung liền nhau dữ liệu ngẫu nhiên; Scoreboard kiểm RXDATA và cờ.
// Tiêu chí đạt: 48 khung đúng dữ liệu, không cờ lỗi, không overrun.
task automatic t_d4_19();
  set_watchdog(24.0 * 2.0 * 3.0 * fr_of(cfg_of_index(23), 6) + 1.0e6);
  tb_start();
  rx_sweep(6, -0.02, 2, "D4.19 115200 δ=-0.02");
endtask
