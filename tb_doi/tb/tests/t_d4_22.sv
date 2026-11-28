// D4.22 — spec 6.2 (REQ-RX-12, cộng điểm F4): bộ thu 24 dạng khung ở 115 200 baud, bên phát nhanh δ = +3,0 %.
// Nội dung kiểm: rx_sweep(6, +0,03, 1). ASSUMPTION: chỉ là mức cộng điểm, không bắt buộc.
// Tiêu chí đạt: 24 khung đúng.
task automatic t_d4_22();
  set_watchdog(24.0 * 3.0 * fr_of(cfg_of_index(23), 6) + 1.0e6);
  tb_start();
  rx_sweep(6, 0.03, 1, "D4.22 115200 δ=+0.03");
endtask
