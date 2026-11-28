// D4.25 — spec 6.2 (REQ-RX-05): xung thấp ngắn hơn 0,4 bit không tạo khung, ở 9 600, 57 600, 115 200 baud.
// Nội dung kiểm: mỗi tốc độ 5 xung độ rộng ngẫu nhiên 0,05–0,39 bit; đọc STAT ở 2 bit và 12 bit sau xung.
// Tiêu chí đạt: STAT = 0x1 ở 30 lần đọc; một khung đúng ở cuối mỗi tốc độ.
task automatic t_d4_25();
  int bis [3] = '{2, 5, 6};
  set_watchdog(3.0 * 5.0 * 16.0 * bit_ns(9600) + 1.0e6);
  tb_start();
  foreach (bis[k]) begin
    real b = bit_ns(BAUD_RATE[bis[k]]);
    uart_setup(mk_cfg(8), bis[k]);
    repeat (5) begin
      real w = 0.05 + 0.34 * real'($urandom_range(0, 100)) / 100.0;
      utx.glitch(w * b);
      #(2.0 * b);
      rd_chk(ADDR_STAT, STAT_RESET, $sformatf("%0d: STAT 2 bit sau xung %.2f bit", BAUD_RATE[bis[k]], w));
      #(10.0 * b);
      rd_chk(ADDR_STAT, STAT_RESET, $sformatf("%0d: STAT 12 bit sau xung %.2f bit", BAUD_RATE[bis[k]], w));
    end
    rx_and_check(8'($urandom), mk_cfg(8), b, $sformatf("D4.25 %0d khung sau xung", BAUD_RATE[bis[k]]));
  end
endtask
