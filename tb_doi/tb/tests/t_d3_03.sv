// D3.03 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 9 600 baud, 2 mẫu mỗi dạng (0x55 và ngẫu nhiên).
// Nội dung kiểm: tx_sweep(2, 2).
// Tiêu chí đạt: 48 khung đúng.
task automatic t_d3_03();
  set_watchdog(48.0 * 3.0 * fr_of(cfg_of_index(23), 2) + 1.0e6);
  tb_start();
  tx_sweep(2, 2, "D3.03 9600");
endtask
