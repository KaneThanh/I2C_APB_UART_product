// D1.07 — spec 4.4: CTRL luôn đọc 0; start_tx cần pwdata[0] = 1 và pstrb[0] = 1, soft_rst cần pwdata[8] = 1 và pstrb[1] = 1.
// Nội dung kiểm: 32 lệnh ghi CTRL ngẫu nhiên với bit 0 và bit 8 = 0; start_tx với pstrb = 1110; soft_rst với pstrb = 1101;
//   sau mỗi lệnh đọc CTRL = 0; thanh ghi khác giữ nguyên; không khung nào trên tx.
// Tiêu chí đạt: CTRL = 0, pslverr = 0, không khung, thanh ghi không bị reset.
task automatic t_d1_07();
  logic [31:0] w;
  set_watchdog(2_000_000.0);
  tb_start();
  wr(ADDR_TXDATA, 32'h96);
  wr(ADDR_CFG, 32'h1B);
  wr(ADDR_BAUD, 32'h900D);
  wr(ADDR_IER, 32'h4);
  urx.configure(mk_cfg(8, 0, 1, 1), bit_ns(115200));
  repeat (32) begin
    w = $urandom;
    w[0] = 1'b0;
    w[8] = 1'b0;
    wr(ADDR_CTRL, w, 4'($urandom));
    rd_chk(ADDR_CTRL, 32'h0, $sformatf("CTRL đọc 0 sau ghi 0x%08h", w));
  end
  wr(ADDR_CTRL, CTRL_START_TX, 4'b1110);
  rd_chk(ADDR_CTRL, 32'h0, "CTRL sau start_tx thiếu pstrb[0]");
  wr(ADDR_CTRL, CTRL_SOFT_RST | 32'h1, 4'b1100);
  wr(ADDR_CTRL, CTRL_SOFT_RST, 4'b1101);
  cyc(3);
  check_model_regs("D1.07 soft_rst thiếu pstrb[1] không reset");
  #(15.0 * bit_ns(115200));
  check(urx.pending() == 0, $sformatf("không có khung trên tx, thu được %0d", urx.pending()));
endtask
