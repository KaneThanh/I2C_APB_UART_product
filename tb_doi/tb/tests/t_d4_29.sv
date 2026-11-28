// D4.29 — spec 6.2: sai parity và sai stop cùng một khung: parity_err = 1 và frame_err = 1.
// Nội dung kiểm: 8E1 (parity + stop 1), 7O2 (parity + stop 1), 6E2 (parity + stop 2), 5O1 (parity + stop 1) ở 57 600 baud.
// Tiêu chí đạt: 4 khung đủ hai cờ, dữ liệu đúng; khung đúng sau đó không cờ.
task automatic t_d4_29();
  frame_cfg_t cs [4] = '{mk_cfg(8, 0, 1, 1), mk_cfg(7, 1, 1, 0), mk_cfg(6, 1, 1, 1), mk_cfg(5, 0, 1, 0)};
  bit s2 [4] = '{1'b0, 1'b0, 1'b1, 1'b0};
  set_watchdog(3_000_000.0);
  tb_start();
  foreach (cs[k]) begin
    uart_setup(cs[k], 5);
    rx_err_case(8'($urandom), cs[k], 5, 1'b1, !s2[k], s2[k], "D4.29 hai lỗi");
    rx_err_case(8'($urandom), cs[k], 5, 1'b0, 1'b0, 1'b0, "D4.29 khung đúng");
  end
endtask
