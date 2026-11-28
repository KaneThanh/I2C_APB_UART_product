// D5.01 — spec 6.2: overrun khi khung thứ hai tới lúc rx_done = 1, với 8N1, 5E2, 7O1 ở 115 200 baud.
// Nội dung kiểm: hai khung liền nhau không đọc: rx_done = 1, overrun = 1, parity_err = frame_err = 0, RXDATA = khung đầu; đọc RXDATA
//   xoá cờ; khung thứ ba nhận bình thường.
// Tiêu chí đạt: 3 dạng × 3 khung đúng cờ và dữ liệu.
task automatic t_d5_01();
  frame_cfg_t cs [3] = '{mk_cfg(8), mk_cfg(5, 1, 1, 1), mk_cfg(7, 0, 1, 0)};
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(3_000_000.0);
  tb_start();
  foreach (cs[k]) begin
    logic [7:0] d1 = 8'($urandom), d2 = 8'($urandom);
    uart_setup(cs[k], BAUD_I115200);
    utx.send(d1, cs[k], b);
    utx.send(d2, cs[k], b);
    #(b);
    rd_stat(s);
    check(s[ST_RX_DONE] === 1'b1 && s[ST_OVERRUN] === 1'b1 && s[ST_PARITY_ERR] === 1'b0 && s[ST_FRAME_ERR] === 1'b0,
          $sformatf("%s: STAT = 0x%02h, kỳ vọng rx_done, overrun", cfg_str(cs[k]), s[7:0]));
    rd(ADDR_RXDATA, r);
    check_eq(r, {24'h0, data_mask(cs[k], d1)}, $sformatf("%s: RXDATA giữ khung đầu", cfg_str(cs[k])));
    rd_chk(ADDR_STAT, STAT_RESET, $sformatf("%s: STAT sau đọc RXDATA", cfg_str(cs[k])));
    rx_and_check(8'($urandom), cs[k], b, $sformatf("D5.01 %s khung thứ ba", cfg_str(cs[k])));
  end
endtask
