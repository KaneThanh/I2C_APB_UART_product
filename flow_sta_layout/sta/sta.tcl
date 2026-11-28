# sta.tcl - OpenSTA, one corner. Pre-layout (Yosys netlist, ideal clock, no wire RC) or
# post-layout (LibreLane netlist + SPEF, propagated clock). The SDC picks the clock model from
# OPENLANE_SDC_IDEAL_CLOCKS, which the Makefile sets: 1 before layout, 0 after.
#
# Environment: TOP NETLIST SDC LIB OUT CORNER (required); SPEF, ASYNC_IN (optional).
# Report order follows docs/sta/STA_toi_uu_DC_ICC.md section 6: constraint checks, violators first,
# then path detail, then summary.
#   check_setup.rpt  unconstrained endpoints, missing clocks, loops      (= check_timing)
#   clocks.rpt       clock period, latency model, propagated or ideal
#   violators.rpt    every setup/hold/recovery/removal/slew/cap/fanout violator (= report_constraint)
#   setup.rpt        5 worst setup paths per path group (in2reg, reg2reg, reg2out, in2out)
#   hold.rpt         5 worst hold paths per path group
#   recrem.rpt       worst recovery/removal paths on the asynchronous reset
#   exceptions.rpt   hold paths from the asynchronous inputs (must be none: proves the false path took effect)
#   skew.rpt         local clock skew (post-layout only)
#   power.rpt        default-activity power (tt only)
#   summary.txt      one line of numbers
foreach v {TOP NETLIST SDC LIB OUT CORNER} {
    if {![info exists ::env($v)] || $::env($v) eq ""} { puts "sta.tcl: missing environment variable $v"; exit 2 }
}
set top    $::env(TOP)
set out    $::env(OUT)
set corner $::env(CORNER)
set spef   [expr {[info exists ::env(SPEF)] ? $::env(SPEF) : ""}]
set post   [expr {$spef ne ""}]
file mkdir $out

read_liberty $::env(LIB)
read_verilog $::env(NETLIST)
link_design  $top
if {$post} { read_spef $spef }
read_sdc $::env(SDC)

set fields {capacitance slew input_pins nets fanout}

# ---- 1. constraint checks -------------------------------------------------------------------------
check_setup -verbose > $out/check_setup.rpt
report_clock_properties > $out/clocks.rpt

# ---- 2. violators first -----------------------------------------------------------------------------
report_check_types -max_delay -min_delay -recovery -removal \
    -max_slew -max_capacitance -max_fanout -violators -digits 3 > $out/violators.rpt

# ---- 3. path detail -------------------------------------------------------------------------------
report_checks -path_delay max -group_path_count 5 -format full_clock_expanded -fields $fields -digits 3 > $out/setup.rpt
report_checks -path_delay min -group_path_count 5 -format full_clock_expanded -fields $fields -digits 3 > $out/hold.rpt
report_check_types -recovery -removal -verbose -digits 3 > $out/recrem.rpt

set n_async_hold 0
if {[info exists ::env(ASYNC_IN)] && $::env(ASYNC_IN) ne ""} {
    set ports [get_ports $::env(ASYNC_IN)]
    report_checks -path_delay min -from $ports -digits 3 > $out/exceptions.rpt
    # -1 = this OpenSTA build has no find_timing_paths with these options; read exceptions.rpt by eye
    if {[catch {set n_async_hold [llength [find_timing_paths -path_delay min -from $ports -group_path_count 1000]]}]} {
        set n_async_hold -1
    }
}
if {$post} { report_clock_skew -digits 3 > $out/skew.rpt }
if {$corner eq "tt"} { report_power > $out/power.rpt }

# ---- 4. summary ---------------------------------------------------------------------------------
set period [get_property [lindex [all_clocks] 0] period]
set sws  [worst_slack -max]
set stns [total_negative_slack -max]
set hws  [worst_slack -min]
set htns [total_negative_slack -min]
set nslew [sta::max_slew_violation_count]
set ncap  [sta::max_capacitance_violation_count]
set nfan  [sta::max_fanout_violation_count]
set line [format "%s %s setup_ws=%.3f setup_tns=%.3f hold_ws=%.3f hold_tns=%.3f max_slew=%d max_cap=%d max_fanout=%d async_hold_paths=%d" \
    [expr {$post ? "post" : "pre"}] $corner $sws $stns $hws $htns $nslew $ncap $nfan $n_async_hold]

set notes {}
# Zero-wire sanity check: without wire RC, setup must pass or miss by at most 1 % of the period.
if {!$post && $sws < -0.01 * $period} { lappend notes "NOT READY FOR LAYOUT: setup fails with zero wire load; fix RTL or SDC" }
if {$n_async_hold > 0} { lappend notes "EXCEPTION NOT APPLIED: hold paths remain from asynchronous inputs" }
if {$n_async_hold < 0} { lappend notes "check exceptions.rpt by eye: it must say no paths" }
# Before layout nothing is buffered (reset and clock nets fan out to every flip-flop): the resizer fixes this.
if {!$post && $nslew + $ncap + $nfan > 0} { lappend notes "info: design-rule violations before layout are expected on unbuffered high-fanout nets" }
if {$post && $nslew + $ncap + $nfan > 0} { lappend notes "FAIL: design-rule violations after layout" }

set fh [open $out/summary.txt w]
puts $fh $line
foreach n $notes { puts $fh $n }
close $fh
puts $line
foreach n $notes { puts $n }
