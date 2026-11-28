// D6.08 — spec 4.4, 5.2 (SI-01): ghi CTRL có cả soft_rst và start_tx: không lỗi kể cả khi tx_done = 0; reset mềm thắng, không
//   khung mới. ASSUMPTION: theo SI-01 của khung chấm (soft_rst không bao giờ lỗi).
// Nội dung kiểm: (1) rảnh: TXDATA = 0x66, ghi CTRL = 0x101 → pslverr = 0, không khung, TXDATA = 0; (2) đang phát 0x77 ở 9 600 baud:
//   ghi CTRL = 0x101 → pslverr = 0, tx = 1 sau 2 chu kỳ, thanh ghi reset, không khung mới.
// Tiêu chí đạt: pslverr = 0 cả hai lần; không khung nào ngoài khung dở bị cắt.
task automatic t_d6_08();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  logic [31:0] s;
  set_watchdog(6.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I115200);
  wr(ADDR_TXDATA, 32'h66);
  wr(ADDR_CTRL, CTRL_SOFT_RST | CTRL_START_TX);
  apb.idle(2);
  rm.reset();
  check_model_regs("(1) sau soft_rst + start_tx khi rảnh");
  hold_tx_high(2.0 * frame_ns(c, bit_ns(9600)), "(1) không khung");
  check(urx.pending() == 0, "(1) không khung trên tx");
  uart_setup(c, BAUD_I9600);
  tx_char(8'h77);
  rd_stat(s);
  #(3.0 * b);
  wr(ADDR_CTRL, CTRL_SOFT_RST | CTRL_START_TX);
  cyc(2);
  check(vuart.tx === 1'b1, "(2) tx = 1 sau soft_rst");
  rm.reset();
  check_model_regs("(2) sau soft_rst + start_tx khi đang phát");
  hold_tx_high(2.0 * frame_ns(c, b), "(2) không khung mới");
endtask
