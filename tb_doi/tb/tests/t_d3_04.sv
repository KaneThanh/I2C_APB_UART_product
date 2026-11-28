// D3.04 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 19 200 baud, 2 mẫu mỗi dạng.
// Nội dung kiểm: tx_sweep(3, 2).
// Tiêu chí đạt: 48 khung đúng.
task automatic t_d3_04();
  set_watchdog(48.0 * 3.0 * fr_of(cfg_of_index(23), 3) + 1.0e6);
  tb_start();
  tx_sweep(3, 2, "D3.04 19200");
endtask
