// D3.27 — spec 6.1: không có khung giả trên tx khi chỉ đổi cấu hình và TXDATA mà không ghi start_tx.
// Nội dung kiểm: 30 lần ghi CFG (tx_dis = 0), BAUD, TXDATA ngẫu nhiên hợp lệ; lấy mẫu tx mỗi chu kỳ trong toàn bộ thời gian + 1 ms.
// Tiêu chí đạt: tx = 1 ở mọi mẫu.
task automatic t_d3_27();
  int n_low = 0;
  bit stop = 1'b0;
  set_watchdog(3_000_000.0);
  tb_start();
  fork
    while (!stop) begin
      #(T_PCLK_NS);
      if (vuart.tx !== 1'b1) n_low++;
    end
  join_none
  repeat (30) begin
    wr(ADDR_CFG, {25'h0, 1'($urandom), 1'b0, 5'($urandom)});
    wr(ADDR_BAUD, {16'h0, BAUD_REG[$urandom_range(0, 9)]});
    wr(ADDR_TXDATA, $urandom & 32'hFF);
  end
  #(1_000_000.0);
  stop = 1'b1;
  #1;
  check(n_low == 0, $sformatf("tx giữ 1 suốt test, có %0d mẫu tx = 0", n_low));
endtask
