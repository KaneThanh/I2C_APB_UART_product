// d_lib — tiện ích của bộ test đội (mã D1.01–D7.04, tương đương 7 nhóm G của bộ chấm ẩn H): ghi có dự đoán lỗi,
// chờ chu kỳ, kiểm tx giữ 1, kiểm irq theo công thức spec mục 7, chạy chùm khung có tiêm lỗi.

  // Ghi APB với pslverr kỳ vọng lấy từ RegModel (E1–E5, spec 5.2); cập nhật mô hình khi không lỗi
  task automatic wr_pred(input logic [11:0] a, input logic [31:0] w, input logic [3:0] strb = 4'hF);
    int e;
    e = rm.predict_err(a, 1'b1, strb, w);
    cov.sample_err(e);
    wr(a, w, strb, e != E_NONE);
  endtask

  // Chờ n sườn lên pclk rồi lệch 1 ns để đọc tín hiệu đã ổn định
  task automatic cyc(int n);
    repeat (n) @(vapb.cb);
    #1;
  endtask

  function automatic real fr_of(frame_cfg_t c, int bi);
    return frame_ns(c, bit_ns(BAUD_RATE[bi]));
  endfunction

  // tx phải giữ 1 trong dur_ns (lấy mẫu mỗi chu kỳ pclk)
  task automatic hold_tx_high(real dur_ns, string tag);
    real t_end;
    int  bad;
    t_end = $realtime + dur_ns;
    bad   = 0;
    while ($realtime < t_end) begin
      #(T_PCLK_NS);
      if (vuart.tx !== 1'b1) bad++;
    end
    check(bad == 0, $sformatf("%s: tx = 0 ở %0d mẫu, kỳ vọng giữ 1", tag, bad));
  endtask

  // irq kỳ vọng theo spec mục 7 từ IER và STAT; kiểm sau 2 chu kỳ (REQ-IRQ-03)
  function automatic bit irq_expect(logic [2:0] ier, logic [31:0] s);
    return (ier[0] & s[ST_TX_DONE]) | (ier[1] & s[ST_RX_DONE]) |
           (ier[2] & (s[ST_PARITY_ERR] | s[ST_FRAME_ERR] | s[ST_OVERRUN]));
  endfunction

  task automatic irq_chk(bit exp, string tag);
    cyc(2);
    check(vuart.irq === exp, $sformatf("%s: irq = %b, kỳ vọng %b", tag, vuart.irq, exp));
  endtask

  // Đọc STAT, kiểm irq theo công thức với IER của mô hình
  task automatic irq_formula_chk(string tag);
    logic [31:0] s;
    rd_stat(s);
    irq_chk(irq_expect(rm.ier[2:0], s), $sformatf("%s (IER=%0d STAT=0x%02h)", tag, rm.ier[2:0], s[7:0]));
  endtask

  // Chờ hết khung dở trên tx rồi bỏ khung rác UartExtRx đã thu
  task automatic drain_tx(real ns);
    #(ns);
    urx.flush();
  endtask

  // Nhận một khung có lỗi tiêm, kiểm cờ, đọc RXDATA, kiểm cờ đã xoá (bọc rx_and_check với tag theo cfg)
  task automatic rx_err_case(logic [7:0] d, frame_cfg_t c, int bi, bit ip, bit is1, bit is2, string tag);
    rx_and_check(d, c, bit_ns(BAUD_RATE[bi]), $sformatf("%s %s 0x%02h p%0d s%0d%0d", tag, cfg_str(c), d, ip, is1, is2), ip, is1, is2);
  endtask
