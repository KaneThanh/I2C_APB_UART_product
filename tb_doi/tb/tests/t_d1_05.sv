// D1.05 — spec 4.3, 5.2 E5: BAUD[15:0] đọc ghi được, [31:16] rfu; giá trị có div_int = 0 bị từ chối.
// Nội dung kiểm: walking-one 32 bit và 32 giá trị ngẫu nhiên, pslverr dự đoán theo E5; đọc lại so với mô hình.
// Tiêu chí đạt: BAUD đúng mô hình sau mỗi lệnh ghi; pslverr đúng.
task automatic t_d1_05();
  logic [31:0] w;
  set_watchdog(500_000.0);
  tb_start();
  for (int i = 0; i < 64; i++) begin
    w = (i < 32) ? (32'h1 << i) : $urandom;
    wr_pred(ADDR_BAUD, w);
    rd_chk(ADDR_BAUD, rm.exp_read(ADDR_BAUD), $sformatf("BAUD ghi 0x%08h", w));
  end
endtask
