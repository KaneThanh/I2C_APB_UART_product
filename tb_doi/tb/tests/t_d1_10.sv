// D1.10 — spec 4, 5.1, 5.2: 400 giao dịch ngẫu nhiên liền nhau (không idle) tới thanh ghi hợp lệ và địa chỉ sai.
// Nội dung kiểm: random_xfers với idle_mode = 0; pslverr và prdata dự đoán bằng RegModel.
// Tiêu chí đạt: mọi giao dịch đúng; đọc lại 5 thanh ghi khớp mô hình.
task automatic t_d1_10();
  set_watchdog(2_000_000.0);
  tb_start();
  apb.idle_mode = 0;
  random_xfers(400, "D1.10");
  check_model_regs("cuối D1.10");
endtask
