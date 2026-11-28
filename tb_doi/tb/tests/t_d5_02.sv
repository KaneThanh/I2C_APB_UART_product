// D5.02 — spec 6.2: bốn khung liền nhau không đọc: RXDATA vẫn giữ khung đầu, overrun = 1.
// Nội dung kiểm: 8N1 ở 115 200: 4 khung; STAT rx_done = overrun = 1; RXDATA = khung 1; STAT sạch sau đọc.
// Tiêu chí đạt: dữ liệu và cờ đúng.
task automatic t_d5_02();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [7:0] d [4];
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  foreach (d[i]) begin
    d[i] = 8'($urandom);
    utx.send(d[i], c, b);
  end
  #(b);
  rd_stat(s);
  check(s[ST_RX_DONE] === 1'b1 && s[ST_OVERRUN] === 1'b1, $sformatf("STAT = 0x%02h có rx_done, overrun", s[7:0]));
  rd(ADDR_RXDATA, r);
  check_eq(r, {24'h0, d[0]}, "RXDATA giữ khung đầu sau 4 khung");
  rd_chk(ADDR_STAT, STAT_RESET, "STAT sau đọc RXDATA");
endtask
