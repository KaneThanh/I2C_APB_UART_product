// D2.04 — spec 5.2 E3 (SI-04): ghi TXDATA khi tx_done = 0 với 16 giá trị pstrb; E3 chỉ khi pstrb[0] = 1.
// Nội dung kiểm: phát 0x3C ở 2 400 baud 8N1; trong lúc phát ghi TXDATA dữ liệu ngẫu nhiên với pstrb 0000–1111; đọc lại TXDATA =
//   0x3C sau mỗi lệnh; sau tx_done đúng một khung 0x3C.
// Tiêu chí đạt: pslverr = pstrb[0]; TXDATA giữ 0x3C; một khung.
task automatic t_d2_04();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s;
  rx_frame_t f;
  bit ok;
  set_watchdog(5.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'h3C);
  rd_stat(s);
  for (int k = 0; k < 16; k++) begin
    wr_pred(ADDR_TXDATA, $urandom, 4'(k));
    rd_chk(ADDR_TXDATA, 32'h3C, $sformatf("TXDATA giữ 0x3C sau ghi pstrb=%04b", 4'(k)));
  end
  wait_tx_done(2.0 * fr, "D2.04");
  get_frame(fr, "D2.04", ok, f);
  if (ok) check_frame(f, 8'h3C, c, b, "D2.04 khung");
  #(fr);
  check(urx.pending() == 0, $sformatf("đúng một khung, thừa %0d", urx.pending()));
endtask
