// D2.01 — spec 5.2 E1: mọi địa chỉ không căn 4 byte trong 0x000–0x01B, 0x01C, 0x020–0xFFF ngẫu nhiên và biên.
// Nội dung kiểm: 21 địa chỉ lệch, 0x01C, 0x020, 0x024, 0xFFC, 0xFFF, 0x800 và 16 địa chỉ ngẫu nhiên ≥ 0x020: đọc trả 0 với
//   pslverr = 1, ghi 0xFFFF_FFFF với pslverr = 1; thanh ghi không đổi.
// Tiêu chí đạt: mọi giao dịch có pslverr = 1, prdata = 0; 5 thanh ghi và STAT khớp mô hình.
task automatic t_d2_01();
  logic [11:0] bad [$];
  logic [31:0] d;
  set_watchdog(2_000_000.0);
  tb_start();
  wr(ADDR_TXDATA, 32'h5A);
  wr(ADDR_CFG,    32'h0F);
  wr(ADDR_BAUD,   32'h8145);
  wr(ADDR_IER,    32'h4);
  for (int a = 0; a < 12'h01C; a++) if (a[1:0] != 2'b00) bad.push_back(12'(a));
  bad.push_back(12'h01C); bad.push_back(12'h020); bad.push_back(12'h024);
  bad.push_back(12'hFFC); bad.push_back(12'hFFF); bad.push_back(12'h800);
  repeat (16) bad.push_back(12'($urandom_range(12'h020, 12'hFFF)));
  foreach (bad[i]) begin
    rd(bad[i], d, 1'b1);
    check_eq(d, 32'h0, $sformatf("đọc địa chỉ sai 0x%03h trả 0", bad[i]));
    wr(bad[i], 32'hFFFF_FFFF, 4'hF, 1'b1);
    cov.sample_err(E1);
  end
  check_model_regs("sau E1");
  rd_chk(ADDR_STAT, rm.exp_read(ADDR_STAT), "STAT sau E1");
endtask
