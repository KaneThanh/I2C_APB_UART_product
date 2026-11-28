// D3.25 — spec 6: phát và nhận đồng thời 20 ký tự mỗi chiều ở 57 600 baud 8O2.
// Nội dung kiểm: hai luồng song song như P7.1 với dạng khung khác.
// Tiêu chí đạt: 40 khung đúng, không cờ lỗi.
task automatic t_d3_25();
  frame_cfg_t c = mk_cfg(8, 1, 1, 0);
  real b = bit_ns(BAUD_RATE[5]);
  set_watchdog(60.0 * 3.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, 5);
  fork
    for (int i = 0; i < 20; i++) begin
      logic [7:0] d = 8'($urandom);
      tx_and_check(d, c, b, $sformatf("D3.25 TX %0d", i));
    end
    for (int i = 0; i < 20; i++) begin
      logic [7:0] d = 8'($urandom);
      wait (vuart.rts_n === 1'b0);
      rx_and_check(d, c, b, $sformatf("D3.25 RX %0d", i));
    end
  join
endtask
