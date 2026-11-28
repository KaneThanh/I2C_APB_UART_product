// D6.06 — spec 6.5: soft_rst giữa khung đang nhận: bộ thu về rảnh, không rx_done, thanh ghi về reset; khung sau nhận đúng.
// Nội dung kiểm: 8N1 ở 9 600 baud, bên ngoài phát 0xFF (sau start bit không còn sườn xuống); ở bit 3,5 ghi soft_rst; từ chu kỳ 3
//   STAT = 0x1; sau khi khung kết thúc STAT vẫn 0x1, rts_n = 0; sau đó một khung 115 200 8N1 nhận đúng.
// Tiêu chí đạt: các giá trị đúng.
task automatic t_d6_06();
  frame_cfg_t c = mk_cfg(8);
  real b = bit_ns(BAUD_RATE[BAUD_I9600]);
  set_watchdog(5.0 * frame_ns(c, b) + 1.0e6);
  tb_start();
  uart_setup(c, BAUD_I9600);
  wr(ADDR_IER, IER_RX_DONE);
  fork
    utx.send(8'hFF, c, b);
    begin
      #(3.5 * b);
      soft_reset();
      rd_chk(ADDR_STAT, STAT_RESET, "STAT ngay sau soft_rst");
    end
  join
  #(2.0 * b);
  rd_chk(ADDR_STAT, STAT_RESET, "STAT sau khi khung dở kết thúc");
  check_model_regs("D6.06 thanh ghi sau soft_rst");
  cyc(2);
  check(vuart.rts_n === 1'b0 && vuart.irq === 1'b0, "rts_n = 0, irq = 0 sau soft_rst");
  uart_setup(c, BAUD_I115200);
  rx_and_check(8'h4D, c, bit_ns(115200), "D6.06 khung sau soft_rst");
endtask
