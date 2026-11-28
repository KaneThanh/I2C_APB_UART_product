// D1.01 — spec mục 2 (REQ-IO-02): output trong và sau reset với độ dài reset 1, 3, 10 chu kỳ, kể cả khi trước đó irq = 1, rts_n = 1.
// Nội dung kiểm: trước lần reset 2 và 3 đặt IER = 0x1 (irq = 1) và CFG.rx_dis = 1 (rts_n = 1); trong reset tx = 1, rts_n = 1,
//   irq = 0, pslverr = 0, pready = 1 ở mọi sườn xuống; sau reset rts_n = 0 từ chu kỳ thứ hai; STAT = 0x1.
// Tiêu chí đạt: mọi mẫu đúng ở cả 3 lần reset.
task automatic t_d1_01();
  int lens [3] = '{1, 3, 10};
  set_watchdog(500_000.0);
  foreach (lens[k]) begin
    if (k > 0) begin
      wr(ADDR_IER, IER_TX_DONE);
      wr(ADDR_CFG, 32'h43);
      cyc(2);
      check(vuart.irq === 1'b1 && vuart.rts_n === 1'b1, $sformatf("lần %0d: irq = 1, rts_n = 1 trước reset", k));
    end
    apb.assert_reset();
    #1;
    for (int i = 0; i < lens[k]; i++) begin
      @(negedge vapb.pclk);
      check({vuart.tx, vuart.rts_n, vuart.irq, vapb.pslverr, vapb.pready} === 5'b11001,
            $sformatf("reset %0d chu kỳ, chu kỳ %0d: tx rts_n irq pslverr pready = %b%b%b%b%b", lens[k], i,
                      vuart.tx, vuart.rts_n, vuart.irq, vapb.pslverr, vapb.pready));
    end
    apb.release_reset();
    rm.reset();
    for (int i = 0; i < 4; i++) begin
      @(negedge vapb.pclk);
      check(vuart.tx === 1'b1 && vuart.irq === 1'b0 && vapb.pslverr === 1'b0 && vapb.pready === 1'b1,
            $sformatf("sau reset %0d chu kỳ, chu kỳ %0d", lens[k], i));
      if (i >= 1) check(vuart.rts_n === 1'b0, $sformatf("sau reset %0d chu kỳ, chu kỳ %0d: rts_n = %b", lens[k], i, vuart.rts_n));
    end
    rd_chk(ADDR_STAT, STAT_RESET, $sformatf("STAT sau reset %0d chu kỳ", lens[k]));
  end
endtask
