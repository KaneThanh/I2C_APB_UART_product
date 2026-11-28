// D1.04 — spec 4.2: CFG[6:0] đọc ghi được, [31:7] rfu đọc 0; STAT[5:4] là bản sao CFG[6:5].
// Nội dung kiểm: walking-one 32 bit và 32 giá trị ngẫu nhiên; sau mỗi lệnh ghi đọc CFG và STAT.
// Tiêu chí đạt: CFG đúng mô hình; STAT.tx_dis, STAT.rx_dis khớp CFG[5], CFG[6].
task automatic t_d1_04();
  logic [31:0] w;
  set_watchdog(500_000.0);
  tb_start();
  for (int i = 0; i < 64; i++) begin
    w = (i < 32) ? (32'h1 << i) : $urandom;
    wr_pred(ADDR_CFG, w);
    rd_chk(ADDR_CFG,  rm.exp_read(ADDR_CFG),  $sformatf("CFG ghi 0x%08h", w));
    rd_chk(ADDR_STAT, rm.exp_read(ADDR_STAT), $sformatf("STAT sau CFG = 0x%02h", rm.cfg[6:0]));
  end
endtask
