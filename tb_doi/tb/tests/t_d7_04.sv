// D7.04 — spec 1, 6: song công 1 000 ký tự mỗi chiều chia 4 đợt 250 ký tự, mỗi đợt dạng khung và tốc độ (19 200–115 200) ngẫu nhiên.
// Nội dung kiểm: 4 × duplex_batch(cfg ngẫu nhiên, tốc độ ngẫu nhiên, 250, 0).
// Tiêu chí đạt: 2 000 khung đúng.
task automatic t_d7_04();
  set_watchdog(1000.0 * 8.0 * fr_of(mk_cfg(8, 1, 1), 3) + 1.0e6);
  tb_start();
  for (int k = 0; k < 4; k++) begin
    frame_cfg_t c = random_cfg();
    int bi = $urandom_range(3, 6);
    duplex_batch(c, bi, 250, 0, $sformatf("D7.04 đợt %0d %s %0d", k, cfg_str(c), BAUD_RATE[bi]));
    cov.sample_frame(c, bi);
  end
endtask
