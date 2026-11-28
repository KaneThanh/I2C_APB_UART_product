// D2.09 — spec 5.2: nhiều loại lỗi xen kẽ khi đang phát (E1, E2, E3, E4, ghi BAUD = 0) và một lệnh hợp lệ (IER).
// Nội dung kiểm: phát 0x42 ở 2 400 baud 8O2; xen 12 lệnh lỗi và 2 lệnh ghi IER hợp lệ; sau tx_done đọc lại mọi thanh ghi.
// Tiêu chí đạt: pslverr đúng từng lệnh; thanh ghi khớp mô hình; đúng một khung 0x42.
task automatic t_d2_09();
  frame_cfg_t c = mk_cfg(8, 1, 1, 0);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  real fr = frame_ns(c, b);
  logic [31:0] s, d;
  rx_frame_t f;
  bit ok;
  set_watchdog(6.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I2400);
  tx_char(8'h42);
  rd_stat(s);
  repeat (2) begin
    wr(12'h01C, 32'h1, 4'hF, 1'b1);
    rd(12'h402, d, 1'b1);
    wr(ADDR_STAT, 32'h0, 4'hF, 1'b1);
    wr(ADDR_TXDATA, 32'h99, 4'h1, 1'b1);
    wr(ADDR_CFG, 32'h03, 4'h1, 1'b1);
    wr(ADDR_BAUD, 32'h0, 4'h3, 1'b1);
    wr_pred(ADDR_IER, 32'($urandom_range(0, 7)));
  end
  wait_tx_done(2.0 * fr, "D2.09");
  check_model_regs("D2.09 sau khung");
  get_frame(fr, "D2.09", ok, f);
  if (ok) check_frame(f, 8'h42, c, b, "D2.09 khung");
  #(fr);
  check(urx.pending() == 0, $sformatf("đúng một khung, thừa %0d", urx.pending()));
endtask
