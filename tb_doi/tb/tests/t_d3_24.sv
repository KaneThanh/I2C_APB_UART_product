// D3.24 — spec 4.3: đổi BAUD giữa các khung qua đủ 7 tốc độ bắt buộc, mỗi lần dạng khung ngẫu nhiên; 14 khung.
// Nội dung kiểm: k = 0..13: tốc độ (k mod 7), uart_setup, một ký tự ngẫu nhiên.
// Tiêu chí đạt: 14 khung đúng dữ liệu và độ rộng bit.
task automatic t_d3_24();
  set_watchdog(2.0 * 3.0 * fr_of(mk_cfg(8, 1, 1), 0) * 2.5 + 2.0e6);
  tb_start();
  for (int k = 0; k < 14; k++) begin
    frame_cfg_t c = random_cfg();
    int bi = 6 - (k % 7);
    logic [7:0] d = 8'($urandom);
    uart_setup(c, bi);
    tx_and_check(d, c, bit_ns(BAUD_RATE[bi]), $sformatf("D3.24 %0d %s 0x%02h", BAUD_RATE[bi], cfg_str(c), d));
    cov.sample_frame(c, bi);
  end
endtask
