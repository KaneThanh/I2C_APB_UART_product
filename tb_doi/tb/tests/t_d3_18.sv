// D3.18 — spec 6.3 (REQ-TX-09): cts_n lên 1 ở vị trí ngẫu nhiên giữa khung thì khung vẫn phát đủ; 10 khung ở 115 200 baud.
// Nội dung kiểm: mỗi khung dạng ngẫu nhiên; sau 0,6 tới (số bit − 0,5) bit kể từ start bit đặt cts_n = 1; chờ tx_done; trả cts_n = 0.
// Tiêu chí đạt: 10 khung đủ và đúng.
task automatic t_d3_18();
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(10.0 * 4.0 * 12.0 * b + 1.0e6);
  tb_start();
  for (int i = 0; i < 10; i++) begin
    frame_cfg_t c = random_cfg();
    logic [7:0] d = 8'($urandom);
    real at = 0.6 + (real'(frame_bits(c)) - 1.1) * real'($urandom_range(0, 100)) / 100.0;
    uart_setup(c, BAUD_I115200);
    fork
      tx_and_check(d, c, b, $sformatf("D3.18 #%0d %s cts_n lên ở %.2f bit", i, cfg_str(c), at));
      begin
        @(negedge vuart.tx);
        #(at * b);
        utx.set_cts_n(1'b1);
      end
    join
    utx.set_cts_n(1'b0);
  end
endtask
