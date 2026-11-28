// D4.36 — spec 6.2: 20 khung 8N1 ở 57 600 baud, trước mỗi khung một xung nhiễu 0,1–0,35 bit rồi 1 bit nghỉ.
// Nội dung kiểm: rx_and_check mỗi khung; đếm không có khung thừa (STAT không rx_done sau khi đọc).
// Tiêu chí đạt: 20 khung đúng, không cờ lỗi.
task automatic t_d4_36();
  real b = bit_ns(BAUD_RATE[5]);
  set_watchdog(20.0 * 4.0 * 12.0 * b + 1.0e6);
  tb_start();
  uart_setup(mk_cfg(8), 5);
  for (int i = 0; i < 20; i++) begin
    utx.glitch((0.1 + 0.25 * real'($urandom_range(0, 100)) / 100.0) * b);
    #(1.0 * b);
    rx_and_check(8'($urandom), mk_cfg(8), b, $sformatf("D4.36 #%0d", i));
  end
endtask
