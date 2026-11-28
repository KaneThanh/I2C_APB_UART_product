// D3.26 — spec 6.5: soft_rst giữa khung đang phát ở 3 vị trí (0,5; 4,5; 9,5 bit) với 8E2 ở 9 600 baud.
// Nội dung kiểm: sau lệnh ghi soft_rst: tx = 1 ở chu kỳ thứ 2; STAT = 0x1, CFG = 0, BAUD = 0x900D; sau đó khung 115 200 8N1 đúng.
// Tiêu chí đạt: 3 lần đúng.
task automatic t_d3_26();
  frame_cfg_t c = mk_cfg(8, 1, 1, 1);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  real pos [3] = '{0.5, 4.5, 9.5};
  set_watchdog(12.0 * frame_ns(c, b) + 2.0e6);
  tb_start();
  foreach (pos[k]) begin
    uart_setup(c, BAUD_I9600);
    fork
      tx_char(8'h55);
      begin
        @(negedge vuart.tx);
        #(pos[k] * b);
      end
    join
    wr(ADDR_CTRL, CTRL_SOFT_RST);
    cyc(2);
    check(vuart.tx === 1'b1, $sformatf("tx = 1 hai chu kỳ sau soft_rst ở %.1f bit", pos[k]));
    rm.reset();
    rd_chk(ADDR_STAT, STAT_RESET, "STAT sau soft_rst");
    rd_chk(ADDR_CFG,  32'h0,      "CFG sau soft_rst");
    rd_chk(ADDR_BAUD, BAUD_RESET, "BAUD sau soft_rst");
    hold_tx_high(frame_ns(c, b), "tx giữ 1 sau soft_rst");
    urx.flush();
    uart_setup(mk_cfg(8), BAUD_I115200);
    tx_and_check(8'hA5, mk_cfg(8), bit_ns(115200), $sformatf("D3.26 khung sau soft_rst ở %.1f bit", pos[k]));
  end
endtask
