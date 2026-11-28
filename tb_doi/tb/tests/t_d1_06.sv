// D1.06 — spec 4.6: IER[2:0] đọc ghi được, [31:3] rfu đọc 0.
// Nội dung kiểm: walking-one 32 bit và 32 giá trị ngẫu nhiên; đọc lại; irq theo công thức với tx_done = 1.
// Tiêu chí đạt: IER đúng mô hình, irq = IER[0].
task automatic t_d1_06();
  logic [31:0] w;
  set_watchdog(500_000.0);
  tb_start();
  for (int i = 0; i < 64; i++) begin
    w = (i < 32) ? (32'h1 << i) : $urandom;
    wr_pred(ADDR_IER, w);
    rd_chk(ADDR_IER, rm.exp_read(ADDR_IER), $sformatf("IER ghi 0x%08h", w));
    irq_chk(rm.ier[0], $sformatf("irq với IER = %0d", rm.ier[2:0]));
  end
endtask
