// D3.21 — spec 4.2, 4.5: STAT.tx_dis, STAT.rx_dis là bản sao CFG[5], CFG[6]; rts_n = rx_dis khi rx_done = 0.
// Nội dung kiểm: 4 tổ hợp tx_dis, rx_dis × 3 lần; đọc STAT, kiểm chân rts_n.
// Tiêu chí đạt: 12 giá trị STAT và rts_n đúng.
task automatic t_d3_21();
  set_watchdog(500_000.0);
  tb_start();
  repeat (3)
    for (int k = 0; k < 4; k++) begin
      wr(ADDR_CFG, {25'h0, k[1], k[0], 5'b00011});
      rd_chk(ADDR_STAT, {26'h0, k[1], k[0], 4'b0001}, $sformatf("STAT với tx_dis=%0d rx_dis=%0d", k[0], k[1]));
      cyc(2);
      check(vuart.rts_n === k[1], $sformatf("rts_n = rx_dis = %0d", k[1]));
    end
endtask
