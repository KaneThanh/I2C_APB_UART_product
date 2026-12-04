// Fractional tick generator: k-th tick after clr is k*div_int + floor(k*div_frac/16) cycles later.
// div_int must be >= 1 (rejected upstream). clr must come before the first en.
module baud_gen
  (input pclk,
   input clr,
   input en,
   input [11:0] div_int, input [3:0] div_frac,
   output tick);
  reg [11:0] cnt_q;
  reg [3:0]  acc_q;
  wire [4:0]  acc_sum = {1'b0, acc_q} + {1'b0, div_frac};
  wire        carry   = acc_sum[4];                    // acc + div_frac >= 16
  // tick when cnt_q >= div_int + carry - 1, i.e. (carry ? cnt_q : cnt_q + 1) >= div_int, reusing the counter's +1.
  // >= instead of ==: same ticks while BAUD is constant (cnt_q never passes the target), and a BAUD write during
  // the RX start-bit check (rx_busy = 0, allowed by E4) ticks at once instead of wrapping 4096 cycles.
  // div_int = 0 with no carry never ticks, as before (div_int = 0 is rejected by E5 anyway).
  wire [12:0] inc = {1'b0, cnt_q} + 13'd1;
  wire [12:0] lhs = carry ? {1'b0, cnt_q} : inc;
  assign tick = en & (lhs >= {1'b0, div_int}) & (carry | (div_int != 12'd0));

  // no reset: every user asserts clr before en (TX at the start bit, RX at the start edge), and tick is 0 while en = 0
  always @(posedge pclk)
    if (clr) begin
      cnt_q <= 12'd0;
      acc_q <= 4'd0;
    end else if (en) begin
      if (tick) begin
        cnt_q <= 12'd0;
        acc_q <= acc_sum[3:0];
      end else
        cnt_q <= inc[11:0];
    end
endmodule
