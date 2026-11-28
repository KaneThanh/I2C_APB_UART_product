// D4.33 — spec 6.2 (REQ-RX-02): với N < 8, RXDATA[7:N] = 0 kể cả khi bên ngoài gửi toàn 1.
// Nội dung kiểm: 5N1, 6O1, 7E2 ở 115 200 baud nhận 0xFF và 0xE0 (bên ngoài chỉ gửi N bit thấp).
// Tiêu chí đạt: RXDATA = 0x1F/0x00, 0x3F/0x20, 0x7F/0x60.
task automatic t_d4_33();
  frame_cfg_t cs [3] = '{mk_cfg(5), mk_cfg(6, 0, 1, 0), mk_cfg(7, 1, 1, 1)};
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(2_000_000.0);
  tb_start();
  foreach (cs[k]) begin
    uart_setup(cs[k], BAUD_I115200);
    rx_and_check(8'hFF, cs[k], b, $sformatf("D4.33 %s 0xFF", cfg_str(cs[k])));
    rx_and_check(8'hE0, cs[k], b, $sformatf("D4.33 %s 0xE0", cfg_str(cs[k])));
  end
endtask
