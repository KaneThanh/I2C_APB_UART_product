// D5.03 — spec 6.2: overrun ở 9 600 baud 8E2 và 57 600 baud 6N1; overrun không xoá khi đọc STAT, chỉ xoá khi đọc RXDATA.
// Nội dung kiểm: hai khung không đọc; đọc STAT 3 lần vẫn overrun = 1; đọc RXDATA; STAT sạch.
// Tiêu chí đạt: cờ đúng ở cả hai tốc độ.
task automatic t_d5_03();
  frame_cfg_t cs [2] = '{mk_cfg(8, 1, 1, 1), mk_cfg(6)};
  int bis [2] = '{2, 5};
  logic [31:0] s, r;
  set_watchdog(6.0 * fr_of(cs[0], 2) + 1.0e6);
  tb_start();
  foreach (cs[k]) begin
    real b = bit_ns(BAUD_RATE[bis[k]]);
    logic [7:0] d1 = 8'($urandom);
    uart_setup(cs[k], bis[k]);
    utx.send(d1, cs[k], b);
    utx.send(8'($urandom), cs[k], b);
    #(b);
    repeat (3) begin
      rd_stat(s);
      check(s[ST_RX_DONE] === 1'b1 && s[ST_OVERRUN] === 1'b1, $sformatf("%0d: STAT = 0x%02h giữ overrun", BAUD_RATE[bis[k]], s[7:0]));
    end
    rd(ADDR_RXDATA, r);
    check_eq(r, {24'h0, data_mask(cs[k], d1)}, $sformatf("%0d: RXDATA khung đầu", BAUD_RATE[bis[k]]));
    rd_chk(ADDR_STAT, STAT_RESET, $sformatf("%0d: STAT sau đọc RXDATA", BAUD_RATE[bis[k]]));
  end
endtask
