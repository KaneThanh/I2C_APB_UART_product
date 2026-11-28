// D3.05 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 38 400 baud, 3 mẫu mỗi dạng.
// Nội dung kiểm: tx_sweep(4, 3).
// Tiêu chí đạt: 72 khung đúng.
task automatic t_d3_05();
  set_watchdog(72.0 * 3.0 * fr_of(cfg_of_index(23), 4) + 1.0e6);
  tb_start();
  tx_sweep(4, 3, "D3.05 38400");
endtask
