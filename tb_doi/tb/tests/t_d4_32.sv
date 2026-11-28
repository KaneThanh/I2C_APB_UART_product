// D4.32 — spec 4.5 (REQ-RX-07): rx_busy = 1 trong lúc nhận khung, 0 khi rảnh; rx_done chỉ lên sau stop bit.
// Nội dung kiểm: 8N2 ở 9 600 baud: STAT trước khung = 0x1; ở 2, 5, 9 bit sau start: rx_busy = 1, rx_done = 0; sau khung rx_done = 1,
//   rx_busy = 0.
// Tiêu chí đạt: 5 giá trị STAT đúng; RXDATA đúng.
task automatic t_d4_32();
  frame_cfg_t c = mk_cfg(8, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  logic [31:0] s, r;
  set_watchdog(3.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I9600);
  rd_chk(ADDR_STAT, STAT_RESET, "STAT trước khung");
  fork
    utx.send(8'h69, c, b);
    begin
      real pts [3] = '{2.0, 5.0, 9.0};
      real t0 = $realtime;
      foreach (pts[k]) begin
        #(t0 + pts[k] * b - $realtime);
        rd_stat(s);
        check(s[ST_RX_BUSY] === 1'b1 && s[ST_RX_DONE] === 1'b0, $sformatf("STAT = 0x%02h ở %.0f bit", s[7:0], pts[k]));
      end
    end
  join
  wait_rx_done(2.0 * b, "D4.32", s);
  check(s[ST_RX_BUSY] === 1'b0, "rx_busy = 0 khi rx_done = 1");
  rd(ADDR_RXDATA, r);
  check_eq(r, 32'h69, "D4.32 RXDATA");
endtask
