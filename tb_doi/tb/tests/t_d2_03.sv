// D2.03 — spec 5.2 E2: ghi RXDATA và STAT với 15 giá trị pstrb ≠ 0 khi RXDATA đang giữ byte chưa đọc.
// Nội dung kiểm: nhận 0x5A (8N1, 115 200), ghi RXDATA và STAT với pstrb 0001–1111, dữ liệu 0; RXDATA vẫn 0x5A, STAT vẫn
//   rx_done = 1 (lệnh ghi không xoá cờ); đọc RXDATA xoá cờ.
// Tiêu chí đạt: 30 lệnh ghi có pslverr = 1; RXDATA, STAT không đổi.
task automatic t_d2_03();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  utx.send(8'h5A, c, b);
  wait_rx_done(frame_ns(c, b), "D2.03", s);
  for (int k = 1; k < 16; k++) begin
    wr(ADDR_RXDATA, 32'h0, 4'(k), 1'b1);
    wr(ADDR_STAT,   32'h0, 4'(k), 1'b1);
    cov.sample_err(E2);
  end
  rd_stat(s);
  check(s[ST_RX_DONE] === 1'b1, "rx_done vẫn 1 sau lệnh ghi STAT lỗi");
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h5A, "RXDATA không đổi sau lệnh ghi lỗi");
  rd_chk(ADDR_STAT, rm.exp_read(ADDR_STAT), "STAT sau đọc RXDATA");
endtask
