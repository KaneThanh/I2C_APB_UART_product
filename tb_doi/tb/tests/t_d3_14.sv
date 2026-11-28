// D3.14 — spec 6.3: thời điểm tx_done với 6N2 ở 57 600 baud và 8N2 ở 2 400 baud.
// Nội dung kiểm: tx_done_timing cho 2 cấu hình.
// Tiêu chí đạt: 2 khung đúng, thời điểm đúng.
task automatic t_d3_14();
  set_watchdog(4.0 * fr_of(mk_cfg(8, 1), 0) + 1.0e6);
  tb_start();
  tx_done_timing(mk_cfg(6, 1), 5, 8'h2C, "D3.14 6N2 57600");
  tx_done_timing(mk_cfg(8, 1), 0, 8'hC3, "D3.14 8N2 2400");
endtask
