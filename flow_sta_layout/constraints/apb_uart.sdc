# apb_uart.sdc - timing constraints for the plain APB top (not taped out; used for STA, LEC and GLS).
# Same structure and numbers as tt_um_hust_apb_uart.sdc; only the port names differ. See that file
# for the meaning of OPENLANE_SDC_IDEAL_CLOCKS and of every [ASSUMED] value.

set ideal [expr {[info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] && $::env(OPENLANE_SDC_IDEAL_CLOCKS)}]

# ---- clock -------------------------------------------------------------------------------------
set period   40.0   ;# pclk 25 MHz (ns)
set jitter   0.10   ;# [ASSUMED]
set margin   0.15   ;# [ASSUMED]
set skew_est 0.30   ;# [ASSUMED] pre-CTS only
set hold_mgn 0.05

create_clock -name pclk -period $period [get_ports {pclk}]
set_clock_latency -source 0.0 [get_clocks {pclk}]
if {$ideal} {
    set_clock_uncertainty -setup [expr {$skew_est + $jitter + $margin}] [get_clocks {pclk}]
    set_clock_uncertainty -hold  0.15 [get_clocks {pclk}]
    set_clock_latency    0.50 [get_clocks {pclk}]   ;# [ASSUMED]
    set_clock_transition 0.15 [get_clocks {pclk}]
} else {
    set_propagated_clock [get_clocks {pclk}]
    set_clock_uncertainty -setup [expr {$jitter + $margin}] [get_clocks {pclk}]
    set_clock_uncertainty -hold  $hold_mgn [get_clocks {pclk}]
}

# ---- I/O budget: [ASSUMED] 20 % of the period per side (APB master on the same pclk) ------------
set io_delay [expr {$period * 0.20}]
set in_ports  [get_ports {presetn psel penable pwrite paddr[*] pstrb[*] pwdata[*] rx cts_n}]
set out_ports [get_ports {pready pslverr prdata[*] tx rts_n irq}]
set_input_delay  -max $io_delay -clock [get_clocks {pclk}] $in_ports
set_input_delay  -min 0.0       -clock [get_clocks {pclk}] $in_ports
set_output_delay -max $io_delay -clock [get_clocks {pclk}] $out_ports
set_output_delay -min 0.0       -clock [get_clocks {pclk}] $out_ports

# ---- environment ------------------------------------------------------------------------------
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} [get_ports {pclk}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} $in_ports
set_load -pin_load 0.0334 $out_ports
set_timing_derate -early 0.95
set_timing_derate -late  1.05

# ---- design rules ------------------------------------------------------------------------------
set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]

# ---- exceptions: rx and cts_n are asynchronous and enter 2-FF synchronisers ---------------------
set async_in [get_ports {rx cts_n}]
set_false_path -hold -from $async_in

# ---- path groups ---------------------------------------------------------------------------------
# prdata and pslverr are combinational from paddr/pwrite (spec D7), so in2out is a real APB path here.
group_path -name in2out  -from [all_inputs] -to [all_outputs]
group_path -name in2reg  -from [all_inputs]
group_path -name reg2out -to   [all_outputs]
group_path -name reg2reg -from [all_registers] -to [all_registers] -critical_range [expr {$period * 0.10}] -weight 5
