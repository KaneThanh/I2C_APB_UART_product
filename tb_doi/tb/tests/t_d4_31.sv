// D4.31 — spec 6.2 (REQ-RX-06, SI-08): thời điểm rx_done và rx_busy với 5N1, 8E2 ở 115 200 baud, 7O1 ở 9 600 baud, 6E2 ở 57 600 baud.
// Nội dung kiểm: rx_done_timing: lần đọc đầu thấy rx_done = 1 trong cửa sổ [t_fall + (N − 9/16)b + T, t_fall + (N − 1/2)b + 8T];
//   cùng lần đọc rx_busy = 0, lần đọc trước rx_busy = 1.
// Tiêu chí đạt: 4 khung đúng thời điểm và dữ liệu.
task automatic t_d4_31();
  set_watchdog(3.0 * fr_of(mk_cfg(7, 0, 1), 2) + 1.0e6);
  tb_start();
  rx_done_timing(mk_cfg(5),          6, 8'h15, "D4.31 5N1 115200");
  rx_done_timing(mk_cfg(8, 1, 1, 1), 6, 8'hE1, "D4.31 8E2 115200");
  rx_done_timing(mk_cfg(7, 0, 1, 0), 2, 8'h4E, "D4.31 7O1 9600");
  rx_done_timing(mk_cfg(6, 1, 1, 1), 5, 8'h2B, "D4.31 6E2 57600");
endtask
