// D3.15 — spec 6.1, REQ-TX-07: 20 ký tự phát liên tiếp (start_tx ngay khi tx_done = 1) ở 115 200 baud 8N1.
// Nội dung kiểm: tx_and_check lặp 20 lần với dữ liệu ngẫu nhiên.
// Tiêu chí đạt: 20 khung đúng, không khung thừa.
task automatic t_d3_15();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(30.0 * 3.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I115200);
  for (int i = 0; i < 20; i++) begin
    logic [7:0] d = 8'($urandom);
    tx_and_check(d, c, b, $sformatf("D3.15 #%0d 0x%02h", i, d));
  end
  #(2.0 * frame_ns(c, b));
  check(urx.pending() == 0, $sformatf("không khung thừa, thừa %0d", urx.pending()));
endtask
