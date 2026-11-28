// D3.30 — spec 4.3, 6.1: 30 khung với dạng khung và tốc độ ngẫu nhiên trong 19 200–115 200 baud.
// Nội dung kiểm: mỗi khung chọn cfg và tốc độ ngẫu nhiên, uart_setup, tx_and_check.
// Tiêu chí đạt: 30 khung đúng.
task automatic t_d3_30();
  set_watchdog(30.0 * 3.0 * fr_of(mk_cfg(8, 1, 1), 3) + 1.0e6);
  tb_start();
  repeat (30) begin
    frame_cfg_t c = random_cfg();
    int bi = $urandom_range(3, 6);
    logic [7:0] d = 8'($urandom);
    uart_setup(c, bi);
    tx_and_check(d, c, bit_ns(BAUD_RATE[bi]), $sformatf("D3.30 %0d %s 0x%02h", BAUD_RATE[bi], cfg_str(c), d));
    cov.sample_frame(c, bi);
  end
endtask
