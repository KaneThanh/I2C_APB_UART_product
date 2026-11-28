// D5.04 — spec 6.4 (REQ-FC-01, REQ-FC-02): rts_n = 1 khi rx_done = 1, về 0 sau khi đọc RXDATA; 10 khung dạng ngẫu nhiên.
// Nội dung kiểm: mỗi khung: trước khung rts_n = 0; sau rx_done = 1 (2 chu kỳ) rts_n = 1; đọc RXDATA, 2 chu kỳ sau rts_n = 0.
// Tiêu chí đạt: 30 giá trị rts_n đúng; ap_rts_eq không vi phạm.
task automatic t_d5_04();
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(3_000_000.0);
  tb_start();
  for (int i = 0; i < 10; i++) begin
    frame_cfg_t c = random_cfg();
    logic [7:0] d = 8'($urandom);
    uart_setup(c, BAUD_I115200);
    check(vuart.rts_n === 1'b0, $sformatf("#%0d rts_n = 0 trước khung", i));
    utx.send(d, c, b);
    wait_rx_done(2.0 * b, $sformatf("D5.04 #%0d", i), s);
    cyc(2);
    check(vuart.rts_n === 1'b1, $sformatf("#%0d rts_n = 1 khi rx_done = 1", i));
    rd(ADDR_RXDATA, r);
    check_eq(r, {24'h0, data_mask(c, d)}, $sformatf("#%0d RXDATA", i));
    cyc(2);
    check(vuart.rts_n === 1'b0, $sformatf("#%0d rts_n = 0 sau đọc RXDATA", i));
  end
endtask
