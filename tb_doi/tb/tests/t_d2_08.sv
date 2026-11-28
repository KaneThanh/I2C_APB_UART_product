// D2.08 — spec 5.2 E5 (SI-03): 64 lệnh ghi BAUD ngẫu nhiên khi rảnh, một nửa có div_int sau khi ghép lane = 0.
// Nội dung kiểm: chọn pstrb ngẫu nhiên; với xác suất 1/2 xoá các bit div_int nằm trong lane được ghi; xen kẽ đặt BAUD = 0x0100,
//   0x0001 để lane 0 hoặc lane 1 một mình làm div_int = 0.
// Tiêu chí đạt: pslverr đúng dự đoán; BAUD đọc lại khớp mô hình.
task automatic t_d2_08();
  logic [31:0] w;
  logic [3:0]  st;
  set_watchdog(1_000_000.0);
  tb_start();
  for (int i = 0; i < 64; i++) begin
    if (i % 8 == 0) wr_pred(ADDR_BAUD, (i % 16 == 0) ? 32'h0100 : 32'h0001);
    w  = $urandom;
    st = 4'($urandom);
    if ($urandom_range(0, 1)) begin
      if (st[0]) w[7:0]  = 8'h00;
      if (st[1]) w[11:8] = 4'h0;
    end
    wr_pred(ADDR_BAUD, w, st);
    rd_chk(ADDR_BAUD, rm.exp_read(ADDR_BAUD), $sformatf("BAUD sau ghi 0x%08h pstrb=%04b", w, st));
  end
endtask
