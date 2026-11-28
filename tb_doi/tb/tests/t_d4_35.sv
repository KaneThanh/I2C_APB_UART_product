// D4.35 — spec 6.2 (REQ-RX-13): chùm 50 khung liền nhau 8N1 bên phát nhanh 2 % và 30 khung 8E2 bên phát chậm 2 % ở 115 200 baud.
// Nội dung kiểm: rx_burst; CPU đọc từng khung trước khi khung sau kết thúc.
// Tiêu chí đạt: 80 khung đúng, không overrun.
task automatic t_d4_35();
  set_watchdog(100.0 * 3.0 * fr_of(mk_cfg(8, 1, 1), 6) + 1.0e6);
  tb_start();
  apb.idle_mode = 0;
  poll_gap_ns = bit_ns(115200) / 16.0;
  uart_setup(mk_cfg(8), BAUD_I115200);
  rx_burst(mk_cfg(8), bit_ns(115200, 0.02), 50, "D4.35 8N1 +2%");
  uart_setup(mk_cfg(8, 1, 1, 1), BAUD_I115200);
  rx_burst(mk_cfg(8, 1, 1, 1), bit_ns(115200, -0.02), 30, "D4.35 8E2 -2%");
  poll_gap_ns = 0.0;
  cov.sample_frame(mk_cfg(8), BAUD_I115200, 0.02);
  cov.sample_frame(mk_cfg(8, 1, 1, 1), BAUD_I115200, -0.02);
endtask
