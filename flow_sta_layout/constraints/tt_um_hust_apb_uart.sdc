# tt_um_hust_apb_uart.sdc - timing constraints for the Tiny Tapeout wrapper.
#
# One file for every stage. The stage is chosen by OPENLANE_SDC_IDEAL_CLOCKS, the same variable
# LibreLane's base.sdc reads:
#   = 1  pre-CTS model (our synthesis STA, LibreLane STAPrePNR): ideal clock,
#        uncertainty = skew estimate + jitter + margin, estimated network latency and transition.
#   else post-CTS model (LibreLane PnR steps and STAPostPNR, our post-layout STA): propagated clock,
#        uncertainty = jitter + margin only, so skew is not counted twice.
# OpenSTA has no reset_design: every run reads this file into a fresh design.
# Values marked [ASSUMED] are budgets, not measurements. Rules followed: docs/sta/STA_toi_uu_DC_ICC.md.

set ideal [expr {[info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] && $::env(OPENLANE_SDC_IDEAL_CLOCKS)}]

# ---- clock -------------------------------------------------------------------------------------
set period   40.0   ;# pclk 25 MHz, spec REQ-GEN-01 (library time unit: ns)
set jitter   0.10   ;# [ASSUMED] RP2040 clock from PWM/PIO of a crystal PLL
set margin   0.15   ;# [ASSUMED] setup margin; post-CTS setup uncertainty = 0.25 = LibreLane default
set skew_est 0.30   ;# [ASSUMED] pre-CTS skew estimate, ~190 flip-flops in one tile
set hold_mgn 0.05   ;# hold margin; jitter cancels on the same edge

create_clock -name clk -period $period [get_ports {clk}]
set_clock_latency -source 0.0 [get_clocks {clk}]   ;# I/O delays are measured at the tile pin
if {$ideal} {
    set_clock_uncertainty -setup [expr {$skew_est + $jitter + $margin}] [get_clocks {clk}]
    set_clock_uncertainty -hold  0.15 [get_clocks {clk}]   ;# hold is closed after CTS
    set_clock_latency    0.50 [get_clocks {clk}]   ;# [ASSUMED] network latency before CTS
    set_clock_transition 0.15 [get_clocks {clk}]   ;# LibreLane sky130 default
} else {
    set_propagated_clock [get_clocks {clk}]
    set_clock_uncertainty -setup [expr {$jitter + $margin}] [get_clocks {clk}]
    set_clock_uncertainty -hold  $hold_mgn [get_clocks {clk}]
}

# ---- I/O budget ---------------------------------------------------------------------------------
# [ASSUMED] 20 % of the period on each side, the same as LibreLane's IO_DELAY_CONSTRAINT, so results
# compare with the committee's common configuration. Clock port excluded.
set io_delay [expr {$period * 0.20}]
set in_ports  [get_ports {rst_n ena ui_in[*] uio_in[*]}]
set out_ports [get_ports {uo_out[*] uio_out[*] uio_oe[*]}]
set_input_delay  -max $io_delay -clock [get_clocks {clk}] $in_ports
set_input_delay  -min 0.0       -clock [get_clocks {clk}] $in_ports
set_output_delay -max $io_delay -clock [get_clocks {clk}] $out_ports
set_output_delay -min 0.0       -clock [get_clocks {clk}] $out_ports

# ---- environment ------------------------------------------------------------------------------
# LibreLane sky130 defaults: driver inv_2, 33.442 fF load, derate +-5 %.
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} [get_ports {clk}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} $in_ports
set_load -pin_load 0.0334 $out_ports
set_timing_derate -early 0.95
set_timing_derate -late  1.05

# ---- design rules: library-level values, not tightened (DRC outranks timing) -------------------
set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]

# ---- exceptions -------------------------------------------------------------------------------
# rx, cts_n, spi_cs_n, spi_sclk, spi_mosi are asynchronous and each enters a 2-FF synchroniser.
# Setup stays budgeted (an unconstrained path is worse than a pessimistic one); hold has no meaning.
# The spi_cs_n -> spi_miso gate is also asynchronous. rst_n keeps its delays: recovery/removal stay checked.
set async_in [get_ports {ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4]}]
set_false_path -hold -from $async_in

# ---- path groups --------------------------------------------------------------------------------
# I/O budgets are estimates: keep them out of the reg->reg group so they never hide it.
# reg->reg: critical range 10 % of the period, weight 5. I/O groups: weight 1.
group_path -name in2out  -from [all_inputs] -to [all_outputs]
group_path -name in2reg  -from [all_inputs]
group_path -name reg2out -to   [all_outputs]
group_path -name reg2reg -from [all_registers] -to [all_registers] -critical_range [expr {$period * 0.10}] -weight 5
