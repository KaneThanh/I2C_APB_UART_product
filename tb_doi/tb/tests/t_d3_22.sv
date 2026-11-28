// D3.22 — spec 6.1: parity chẵn và lẻ tính trên đúng 5 bit, đủ 32 giá trị với 5E1 và 5O1 ở 115 200 baud; bit [7:5] của TXDATA bị bỏ.
// Nội dung kiểm: TXDATA = {3 bit ngẫu nhiên, v} với v = 0..31; UartExtRx kiểm dữ liệu 5 bit và parity.
// Tiêu chí đạt: 64 khung đúng.
task automatic t_d3_22();
  frame_cfg_t cs [2] = '{mk_cfg(5, 0, 1, 1), mk_cfg(5, 0, 1, 0)};
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(64.0 * 3.0 * 9.0 * b + 1.0e6);
  tb_start();
  foreach (cs[k]) begin
    uart_setup(cs[k], BAUD_I115200);
    for (int v = 0; v < 32; v++)
      tx_and_check({3'($urandom), 5'(v)}, cs[k], b, $sformatf("D3.22 %s v=%0d", cfg_str(cs[k]), v));
    cov.sample_frame(cs[k], BAUD_I115200);
  end
endtask
