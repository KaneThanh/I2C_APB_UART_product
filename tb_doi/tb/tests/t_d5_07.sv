// D5.07 — spec 6.4: luồng 30 khung có điều khiển luồng: bên ngoài chỉ phát khi rts_n = 0, CPU đọc chậm ngẫu nhiên 0–2 khung.
// Nội dung kiểm: 8E1 ở 115 200 baud; Scoreboard kỳ vọng không overrun.
// Tiêu chí đạt: 30 khung đúng, overrun = 0.
task automatic t_d5_07();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  real fr = frame_ns(c, b);
  set_watchdog(30.0 * 5.0 * fr + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I115200);
  fork
    for (int i = 0; i < 30; i++) begin
      logic [7:0] d = 8'($urandom);
      sb.expect_frame(d, 1'b0, 1'b0, 1'b0, $sformatf("D5.07 #%0d", i));
      wait (vuart.rts_n === 1'b0);
      utx.send(d, c, b, 1'b0, 1'b0, 1'b0, 0.5);
    end
    for (int i = 0; i < 30; i++) begin
      logic [31:0] s, r;
      wait_rx_done(4.0 * fr, $sformatf("D5.07 #%0d", i), s);
      #(fr * 2.0 * real'($urandom_range(0, 100)) / 100.0);
      rd_stat(s);
      rd(ADDR_RXDATA, r);
      sb.check_rx(r, s);
    end
  join
endtask
