// D4.30 — spec 4.2 (REQ-RX-14, REQ-FC-03): rx_dis = 1 thì khung trên rx không được nhận, rts_n = 1; rx_dis = 0 nhận bình thường.
// Nội dung kiểm: CFG = 0x43, bên ngoài phát 3 khung; STAT = 0x21 (không rx_busy, không rx_done) ở giữa và sau khung; rts_n = 1;
//   CFG = 0x03: rts_n = 0, một khung đúng.
// Tiêu chí đạt: không khung nào được nhận khi rx_dis = 1; khung sau đúng.
task automatic t_d4_30();
  frame_cfg_t cd = mk_cfg(8, 0, 0, 0, 0, 1);
  frame_cfg_t c  = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(cd, BAUD_I115200);
  cyc(2);
  check(vuart.rts_n === 1'b1, "rts_n = 1 khi rx_dis = 1");
  repeat (3) begin
    fork
      utx.send(8'($urandom), c, b);
      begin
        #(4.5 * b);
        rd_chk(ADDR_STAT, 32'h21, "STAT giữa khung khi rx_dis = 1");
      end
    join
    #(2.0 * b);
    rd_chk(ADDR_STAT, 32'h21, "STAT sau khung khi rx_dis = 1");
    check(vuart.rts_n === 1'b1, "rts_n vẫn 1");
  end
  uart_setup(c, BAUD_I115200);
  cyc(2);
  check(vuart.rts_n === 1'b0, "rts_n = 0 khi rx_dis = 0");
  rx_and_check(8'hC4, c, b, "D4.30 khung khi rx_dis = 0");
endtask
