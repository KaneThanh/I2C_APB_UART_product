// D4.26 — spec 6.2: xung 0,39 bit rồi khung thật bắt đầu sau 0,5 bit nghỉ vẫn được nhận. ASSUMPTION: bộ thu bỏ xung ở mẫu giữa
//   start bit (tick 8, REQ-RX-04) và sẵn sàng bắt sườn kế tiếp ngay sau đó.
// Nội dung kiểm: 8N1 và 7E1 ở 115 200 baud, mỗi dạng 3 lần: glitch 0,39 bit, nghỉ 0,5 bit, khung ngẫu nhiên.
// Tiêu chí đạt: 6 khung đúng, không cờ lỗi.
task automatic t_d4_26();
  frame_cfg_t cs [2] = '{mk_cfg(8), mk_cfg(7, 0, 1, 1)};
  real b = bit_ns(BAUD_RATE[BAUD_I115200]);
  set_watchdog(2_000_000.0);
  tb_start();
  foreach (cs[k]) begin
    uart_setup(cs[k], BAUD_I115200);
    repeat (3) begin
      utx.glitch(0.39 * b);
      #(0.5 * b);
      rx_and_check(8'($urandom), cs[k], b, $sformatf("D4.26 %s sau xung 0,39 bit", cfg_str(cs[k])));
    end
  end
endtask
