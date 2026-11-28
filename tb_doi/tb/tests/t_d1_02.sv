// D1.02 — spec mục 2, 4: reset không đồng bộ giữa lúc TX đang phát và RXDATA đang giữ byte chưa đọc.
// Nội dung kiểm: ghi CFG = 0x1B, BAUD = 0xC0A2 (9 600), IER = 0x7, nhận 0x5A, phát 0xA5; sau 3,5 bit kể từ start bit hạ presetn
//   3 chu kỳ; đọc 7 thanh ghi về giá trị reset; tx giữ 1 trong một khung 9 600 (khung dở không phát tiếp).
// Tiêu chí đạt: 7 giá trị reset đúng; không có khung mới trên tx.
task automatic t_d1_02();
  frame_cfg_t c = mk_cfg(8, 0, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  real fr = frame_ns(c, b);
  set_watchdog(10.0 * fr);
  tb_start();
  uart_setup(c, BAUD_I9600);
  wr(ADDR_IER, 32'h7);
  rx_and_check(8'h3C, c, b, "D1.02 khung trước");
  utx.send(8'h5A, c, b, 1'b0, 1'b0, 1'b0, 1.0);
  fork
    tx_char(8'hA5);
    begin
      @(negedge vuart.tx);
      #(3.5 * b);
    end
  join
  apb.reset(3);
  rm.reset();
  rd_chk(ADDR_TXDATA, 32'h0,      "TXDATA sau reset");
  rd_chk(ADDR_RXDATA, 32'h0,      "RXDATA sau reset");
  rd_chk(ADDR_CFG,    32'h0,      "CFG sau reset");
  rd_chk(ADDR_CTRL,   32'h0,      "CTRL sau reset");
  rd_chk(ADDR_STAT,   STAT_RESET, "STAT sau reset");
  rd_chk(ADDR_BAUD,   BAUD_RESET, "BAUD sau reset");
  rd_chk(ADDR_IER,    32'h0,      "IER sau reset");
  check(vuart.irq === 1'b0, "irq = 0 sau reset");
  hold_tx_high(fr, "D1.02 sau reset giữa khung");
  urx.flush();
endtask
