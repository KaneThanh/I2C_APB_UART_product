// D5.06 — spec 6.4: thời điểm rts_n lên 1 so với rx_done (cả hai cùng nguồn). ASSUMPTION: cửa sổ [t_obs − 3T, t_obs + 2T] với t_obs là
//   sườn kết thúc lần đọc STAT đầu tiên thấy rx_done = 1 (đọc liên tục mỗi 2 chu kỳ, rts_n trễ tối đa 1 chu kỳ).
// Nội dung kiểm: 5 khung 8N1 ở 115 200 baud; ghi thời điểm sườn lên rts_n; đọc STAT liên tục.
// Tiêu chí đạt: 5 lần rts_n lên trong cửa sổ.
task automatic t_d5_06();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  logic [31:0] s, r;
  set_watchdog(2_000_000.0);
  tb_start();
  apb.idle_mode = 0;
  poll_gap_ns = 0.0;
  uart_setup(c, BAUD_I115200);
  for (int i = 0; i < 5; i++) begin
    real t_rts = -1.0, t_obs;
    fork
      utx.send(8'($urandom), c, b);
      begin
        @(posedge vuart.rts_n);
        t_rts = $realtime;
      end
    join_none
    wait_rx_done(frame_ns(c, b) + 2.0 * b, $sformatf("D5.06 #%0d", i), s);
    t_obs = apb.t_access;
    cyc(3);
    check(t_rts >= t_obs - 3.0 * T_PCLK_NS && t_rts <= t_obs + 2.0 * T_PCLK_NS,
          $sformatf("#%0d rts_n lên tại %.1f ns, rx_done thấy tại %.1f ns", i, t_rts, t_obs));
    wait fork;
    rd(ADDR_RXDATA, r);
    cyc(3);
  end
endtask
