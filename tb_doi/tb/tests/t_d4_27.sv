// D4.27 — spec 6.2: parity_err với 5–8 bit dữ liệu, parity chẵn và lẻ; dữ liệu vẫn vào RXDATA; khung đúng tiếp theo xoá cờ.
// Nội dung kiểm: 8 dạng (5E1 … 8O1) ở 115 200 baud: một khung sai parity, một khung đúng.
// Tiêu chí đạt: 16 khung đúng cờ và dữ liệu.
task automatic t_d4_27();
  set_watchdog(3_000_000.0);
  tb_start();
  for (int n = 5; n <= 8; n++)
    for (int ev = 0; ev < 2; ev++) begin
      frame_cfg_t c = mk_cfg(n, 0, 1, ev[0]);
      uart_setup(c, BAUD_I115200);
      rx_err_case(8'($urandom), c, BAUD_I115200, 1'b1, 1'b0, 1'b0, "D4.27 sai parity");
      rx_err_case(8'($urandom), c, BAUD_I115200, 1'b0, 1'b0, 1'b0, "D4.27 đúng parity");
    end
endtask
