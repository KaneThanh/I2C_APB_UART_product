// D1.11 — spec 5.1: giao dịch APB có pha setup dài 1–3 chu kỳ và idle ngẫu nhiên 0–5 chu kỳ.
// Nội dung kiểm: 3 đợt × 120 giao dịch ngẫu nhiên với setup_cycles = 1, 2, 3 và idle_mode = 2.
// Tiêu chí đạt: mọi giao dịch đúng; assertion phía master không vi phạm.
task automatic t_d1_11();
  set_watchdog(5_000_000.0);
  tb_start();
  apb.idle_mode = 2;
  for (int sc = 1; sc <= 3; sc++) begin
    apb.setup_cycles = sc;
    random_xfers(120, $sformatf("D1.11 setup=%0d", sc));
  end
  apb.setup_cycles = 1;
  apb.idle_mode = 0;
  check_model_regs("cuối D1.11");
endtask
