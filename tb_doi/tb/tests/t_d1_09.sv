// D1.09 — spec 5.1: ghi theo 16 tổ hợp pstrb cho TXDATA, CFG, BAUD, IER.
// Nội dung kiểm: mỗi thanh ghi, mỗi pstrb 0000–1111 ghi dữ liệu ngẫu nhiên (pslverr dự đoán, BAUD có thể E5), đọc lại.
// Tiêu chí đạt: 64 lần đọc khớp mô hình ghép lane.
task automatic t_d1_09();
  logic [11:0] regs [4] = '{ADDR_TXDATA, ADDR_CFG, ADDR_BAUD, ADDR_IER};
  logic [31:0] w;
  set_watchdog(1_000_000.0);
  tb_start();
  foreach (regs[r])
    for (int s = 0; s < 16; s++) begin
      w = $urandom;
      wr_pred(regs[r], w, 4'(s));
      rd_chk(regs[r], rm.exp_read(regs[r]), $sformatf("ghi 0x%03h pstrb=%04b data=0x%08h", regs[r], 4'(s), w));
    end
endtask
