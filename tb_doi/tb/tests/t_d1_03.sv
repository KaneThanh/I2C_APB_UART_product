// D1.03 — spec 4.1, 5.1: TXDATA[7:0] đọc ghi được, bit [31:8] là rfu đọc 0.
// Nội dung kiểm: walking-one 32 bit rồi 32 giá trị ngẫu nhiên với pstrb = 1111, đọc lại so với mô hình có mặt nạ 0xFF.
// Tiêu chí đạt: 64 lần đọc đúng, pslverr = 0.
task automatic t_d1_03();
  set_watchdog(300_000.0);
  tb_start();
  for (int i = 0; i < 32; i++) begin
    wr_pred(ADDR_TXDATA, 32'h1 << i);
    rd_chk(ADDR_TXDATA, rm.exp_read(ADDR_TXDATA), $sformatf("TXDATA walking-one bit %0d", i));
  end
  repeat (32) begin
    logic [31:0] w = $urandom;
    wr_pred(ADDR_TXDATA, w);
    rd_chk(ADDR_TXDATA, rm.exp_read(ADDR_TXDATA), $sformatf("TXDATA ghi 0x%08h", w));
  end
endtask
