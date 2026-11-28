// D3.01 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 2 400 baud, 1 mẫu mỗi dạng (0x55).
// Nội dung kiểm: tx_sweep(BAUD_I2400, 1): UartExtRx giải mã start, dữ liệu, parity, stop, đo độ rộng bit ±1,0 %.
// Tiêu chí đạt: 24 khung đúng.
task automatic t_d3_01();
  set_watchdog(24.0 * 3.0 * fr_of(cfg_of_index(23), 0) + 1.0e6);
  tb_start();
  tx_sweep(0, 1, "D3.01 2400");
endtask
