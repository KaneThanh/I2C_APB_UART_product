// D3.02 — spec 4.3, 6.1: bộ phát 24 dạng khung ở 4 800 baud, 1 mẫu mỗi dạng.
// Nội dung kiểm: tx_sweep(1, 1).
// Tiêu chí đạt: 24 khung đúng.
task automatic t_d3_02();
  set_watchdog(24.0 * 3.0 * fr_of(cfg_of_index(23), 1) + 1.0e6);
  tb_start();
  tx_sweep(1, 1, "D3.02 4800");
endtask
