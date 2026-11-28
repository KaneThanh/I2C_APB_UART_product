// D3.28 — spec 4.1, 6.1: start_tx phát giá trị TXDATA mới nhất; ghi lane không phải lane 0 không đổi TXDATA.
// Nội dung kiểm: ghi TXDATA 0x11, 0x22, 0x33; ghi 0xFFFF_FF44 với pstrb 1110; đọc 0x33; start_tx: khung 0x33.
// Tiêu chí đạt: TXDATA đọc 0x33; khung 0x33.
task automatic t_d3_28();
  frame_cfg_t c = mk_cfg(6, 1, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(1_000_000.0);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_TXDATA, 32'h11);
  wr(ADDR_TXDATA, 32'h22);
  wr(ADDR_TXDATA, 32'h33);
  wr(ADDR_TXDATA, 32'hFFFF_FF44, 4'b1110);
  rd_chk(ADDR_TXDATA, 32'h33, "TXDATA giữ 0x33");
  begin
    rx_frame_t f;
    bit ok;
    wr(ADDR_CTRL, CTRL_START_TX);
    wait_tx_done(3.0 * frame_ns(c, b), "D3.28");
    get_frame(frame_ns(c, b), "D3.28", ok, f);
    if (ok) check_frame(f, 8'h33, c, b, "D3.28 khung");
  end
endtask
