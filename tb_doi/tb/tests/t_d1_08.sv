// D1.08 — spec 4.1, 5.1: đọc mọi thanh ghi với 16 giá trị pstrb (lệnh đọc bỏ qua pstrb), pslverr = 0.
// Nội dung kiểm: sau reset và sau khi đặt giá trị khác reset, đọc 7 địa chỉ với pstrb 0000–1111.
// Tiêu chí đạt: 224 lần đọc đúng mô hình.
task automatic t_d1_08();
  logic [31:0] d;
  set_watchdog(1_000_000.0);
  tb_start();
  for (int pass = 0; pass < 2; pass++) begin
    if (pass == 1) begin
      wr(ADDR_TXDATA, 32'hC7);
      wr(ADDR_CFG, 32'h3E);
      wr(ADDR_BAUD, 32'h6051);
      wr(ADDR_IER, 32'h2);
    end
    foreach (REG_ADDR[r])
      for (int s = 0; s < 16; s++) begin
        apb.read(REG_ADDR[r], d, 1'b0, 4'(s));
        check_eq(d, rm.exp_read(REG_ADDR[r]), $sformatf("lần %0d đọc %s pstrb=%04b", pass, REG_NAME[r], 4'(s)));
      end
  end
endtask
