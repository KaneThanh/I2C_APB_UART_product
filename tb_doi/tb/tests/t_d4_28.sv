// D4.28 — spec 6.2: frame_err khi stop bit thứ nhất = 0 (12 dạng 1 stop) và khi stop bit thứ hai = 0 (12 dạng 2 stop).
// Nội dung kiểm: 24 dạng ở 115 200 baud; dạng 1 stop: stop = 0; dạng 2 stop: stop 2 = 0; sau mỗi khung lỗi một khung đúng.
// Tiêu chí đạt: 48 khung đúng cờ và dữ liệu.
task automatic t_d4_28();
  set_watchdog(5_000_000.0);
  tb_start();
  for (int i = 0; i < 24; i++) begin
    frame_cfg_t c = cfg_of_index(i);
    uart_setup(c, BAUD_I115200);
    rx_err_case(8'($urandom), c, BAUD_I115200, 1'b0, !c.stop_bits, c.stop_bits, "D4.28 stop sai");
    rx_err_case(8'($urandom), c, BAUD_I115200, 1'b0, 1'b0, 1'b0, "D4.28 khung đúng");
  end
endtask
