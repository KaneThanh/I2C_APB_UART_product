// D3.16 — spec 4.4 (REQ-TX-02, REQ-TX-03): start_tx thiếu điều kiện không phát; CTRL đọc 0 ngay sau start_tx.
// Nội dung kiểm: TXDATA = 0x96; ghi CTRL 0x1 với pstrb 1110, ghi 0x0, ghi 0xFFFF_FEFE: không khung trong 2 khung thời gian,
//   tx_done = 1; ghi start_tx hợp lệ rồi đọc CTRL ngay = 0; khung 0x96 đúng.
// Tiêu chí đạt: không khung ở phần đầu; một khung 0x96.
task automatic t_d3_16();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  real fr = frame_ns(c, b);
  set_watchdog(2_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_TXDATA, 32'h96);
  wr(ADDR_CTRL, CTRL_START_TX, 4'b1110);
  wr(ADDR_CTRL, 32'h0);
  wr(ADDR_CTRL, 32'hFFFF_FEFE);
  #(2.0 * fr);
  check(urx.pending() == 0, "không khung khi start_tx thiếu điều kiện");
  rd_chk(ADDR_STAT, STAT_RESET, "tx_done = 1, không phát");
  wr(ADDR_CTRL, CTRL_START_TX);
  rd_chk(ADDR_CTRL, 32'h0, "CTRL đọc 0 ngay sau start_tx");
  begin
    rx_frame_t f;
    bit ok;
    wait_tx_done(3.0 * fr, "D3.16");
    get_frame(fr, "D3.16", ok, f);
    if (ok) check_frame(f, 8'h96, c, b, "D3.16 khung");
  end
endtask
