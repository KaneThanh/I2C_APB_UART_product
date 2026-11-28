// D6.07 — spec 6.5: soft_rst khi đang phát ở 2 400 baud và đang giữ byte nhận: CFG, BAUD, IER, TXDATA về reset; rx_done xoá;
//   irq = 0; tx = 1 ở chu kỳ 2; rts_n = 1 ở ít nhất một trong 2 chu kỳ reset; sau đó khung 115 200 phát đúng.
// Nội dung kiểm: CFG = 0x1B, IER = 0x7, nhận 0x5A (irq = 1), phát 0xA5; sau 2,5 bit ghi soft_rst.
// Tiêu chí đạt: mọi giá trị đúng.
task automatic t_d6_07();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I2400]);
  logic r1, r2;
  set_watchdog(5.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I2400);
  wr(ADDR_IER, 32'h7);
  utx.send(8'h5A, c, b);
  #(b);
  fork
    tx_char(8'hA5);
    begin
      @(negedge vuart.tx);
      #(2.5 * b);
    end
  join
  check(vuart.irq === 1'b1, "irq = 1 trước soft_rst (rx_done_ie)");
  wr(ADDR_CTRL, CTRL_SOFT_RST);
  #1;
  r1 = vuart.rts_n;
  @(vapb.cb);
  #1;
  r2 = vuart.rts_n;
  check(vuart.tx === 1'b1, "tx = 1 ở chu kỳ 2 sau soft_rst");
  check(r1 === 1'b1 || r2 === 1'b1, $sformatf("rts_n = 1 trong 2 chu kỳ reset mềm (mẫu %b, %b)", r1, r2));
  @(vapb.cb);
  rm.reset();
  check_model_regs("D6.07 sau soft_rst");
  rd_chk(ADDR_STAT, STAT_RESET, "STAT sau soft_rst");
  cyc(2);
  check(vuart.irq === 1'b0 && vuart.rts_n === 1'b0, "irq = 0, rts_n = 0 sau soft_rst");
  hold_tx_high(frame_ns(c, b), "tx giữ 1 sau soft_rst");
  urx.flush();
  uart_setup(mk_cfg(8), BAUD_I115200);
  tx_and_check(8'h3E, mk_cfg(8), bit_ns(115200), "D6.07 khung sau soft_rst");
endtask
