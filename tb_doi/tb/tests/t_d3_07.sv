// D3.07 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 115 200 baud, 4 mẫu mỗi dạng.
// Nội dung kiểm: tx_sweep(6, 4).
// Tiêu chí đạt: 96 khung đúng.
task automatic t_d3_07();
  set_watchdog(96.0 * 3.0 * fr_of(cfg_of_index(23), 6) + 1.0e6);
  tb_start();
  tx_sweep(6, 4, "D3.07 115200");
endtask
