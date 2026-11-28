// D3.17 — spec 6.3 (REQ-TX-08): start_tx khi cts_n = 1 thì chờ; ở 9 600, 57 600, 115 200 baud với thời gian chờ ngẫu nhiên.
// Nội dung kiểm: cts_n = 1, start_tx, giữ cts_n = 1 trong 0,5–3 khung: tx giữ 1, tx_done = 0; cts_n = 0: khung phát đúng.
// Tiêu chí đạt: 3 khung đúng; tx = 1 suốt thời gian chờ.
task automatic t_d3_17();
  int bis [3] = '{2, 5, 6};
  set_watchdog(30.0 * fr_of(mk_cfg(8, 1, 1), 2) + 1.0e6);
  tb_start();
  foreach (bis[k]) begin
    frame_cfg_t c = cfg_of_index($urandom_range(0, 23));
    real b = bit_ns(BAUD_RATE[bis[k]]);
    real fr = frame_ns(c, b);
    logic [7:0] d = 8'($urandom);
    logic [31:0] s;
    rx_frame_t f;
    bit ok;
    uart_setup(c, bis[k]);
    utx.set_cts_n(1'b1);
    tx_char(d);
    hold_tx_high(fr * (0.5 + 2.5 * real'($urandom_range(0, 100)) / 100.0), $sformatf("D3.17 %0d chờ cts_n", BAUD_RATE[bis[k]]));
    rd_stat(s);
    check(s[ST_TX_DONE] === 1'b0, "tx_done = 0 khi chờ cts_n");
    utx.set_cts_n(1'b0);
    wait_tx_done(3.0 * fr, "D3.17");
    get_frame(fr, "D3.17", ok, f);
    if (ok) check_frame(f, d, c, b, $sformatf("D3.17 %0d %s", BAUD_RATE[bis[k]], cfg_str(c)));
  end
endtask
