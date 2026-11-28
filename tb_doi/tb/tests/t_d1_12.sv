// D1.12 — spec mục 2 (REQ-IO-02), 5.2: reset không đồng bộ giữa pha truy cập của lệnh ghi lỗi (0x020) và của lệnh ghi IER hợp lệ.
// Nội dung kiểm: master giữ psel = penable = 1, hạ presetn giữa chu kỳ truy cập; 2 ns sau: pslverr = 0, tx = 1, rts_n = 1, irq = 0,
//   pready = 1; sau reset IER = 0, thanh ghi về reset.
// Tiêu chí đạt: mọi giá trị đúng; ap_pslverr_zero_in_reset không vi phạm.
task automatic t_d1_12();
  logic [11:0] addrs [2] = '{12'h020, ADDR_IER};
  set_watchdog(500_000.0);
  tb_start();
  wr(ADDR_CFG, 32'h1B);
  wr(ADDR_IER, 32'h1);
  foreach (addrs[k]) begin
    @(vapb.cb);
    vapb.cb.psel    <= 1'b1;
    vapb.cb.penable <= 1'b0;
    vapb.cb.pwrite  <= 1'b1;
    vapb.cb.paddr   <= addrs[k];
    vapb.cb.pwdata  <= 32'h7;
    vapb.cb.pstrb   <= 4'hF;
    @(vapb.cb);
    vapb.cb.penable <= 1'b1;
    @(negedge vapb.pclk);
    if (k == 0) check(vapb.pslverr === 1'b1, "pslverr = 1 ở pha truy cập lệnh ghi 0x020 trước reset");
    vapb.presetn = 1'b0;
    #2;
    check({vuart.tx, vuart.rts_n, vuart.irq, vapb.pslverr, vapb.pready} === 5'b11001,
          $sformatf("reset giữa pha truy cập 0x%03h: tx rts_n irq pslverr pready = %b%b%b%b%b", addrs[k],
                    vuart.tx, vuart.rts_n, vuart.irq, vapb.pslverr, vapb.pready));
    @(vapb.cb);
    vapb.cb.psel    <= 1'b0;
    vapb.cb.penable <= 1'b0;
    repeat (2) @(vapb.cb);
    apb.release_reset();
    rm.reset();
    check_model_regs($sformatf("sau reset giữa truy cập 0x%03h", addrs[k]));
    rd_chk(ADDR_STAT, STAT_RESET, "STAT sau reset");
    wr(ADDR_CFG, 32'h1B);
    wr(ADDR_IER, 32'h1);
  end
endtask
