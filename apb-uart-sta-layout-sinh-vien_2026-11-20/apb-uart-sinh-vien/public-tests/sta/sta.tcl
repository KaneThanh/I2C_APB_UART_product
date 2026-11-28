# sta.tcl — STA trước P&R bằng OpenSTA ở một corner, clock lý tưởng, không có điện dung dây (không SPEF).
# Gọi từ Makefile: CORNER=… LIB=… NETLIST=… SDC=… OUT=… TOP=… sta -no_splash -exit sta.tcl
# Đầu ra trong $OUT: check_setup.rpt (cổng thiếu ràng buộc, vòng tổ hợp), setup.rpt, hold.rpt (10 đường xấu nhất mỗi
# nhóm), checks.rpt (vi phạm max slew, max cap, max fanout), summary.txt (một dòng số tổng hợp).
foreach v {CORNER LIB NETLIST SDC OUT} {
    if {![info exists ::env($v)] || $::env($v) eq ""} { puts "sta.tcl: thiếu biến môi trường $v"; exit 2 }
}
set corner  $::env(CORNER)
set out     $::env(OUT)
set top     [expr {[info exists ::env(TOP)] && $::env(TOP) ne "" ? $::env(TOP) : "tt_um_hust_apb_uart"}]
file mkdir $out

read_liberty $::env(LIB)
read_verilog $::env(NETLIST)
link_design $top
read_sdc $::env(SDC)

set fields {slew cap input_pins fanout}
report_units
check_setup -verbose > $out/check_setup.rpt
report_checks -path_delay max -group_path_count 10 -fields $fields -digits 4 > $out/setup.rpt
report_checks -path_delay min -group_path_count 10 -fields $fields -digits 4 > $out/hold.rpt
report_check_types -max_slew -max_capacitance -max_fanout -violators -digits 4 > $out/checks.rpt

set sws  [worst_slack -max]
set htns [total_negative_slack -min]
set hws  [worst_slack -min]
set stns [total_negative_slack -max]
set nslew [sta::max_slew_violation_count]
set ncap  [sta::max_capacitance_violation_count]
set nfan  [sta::max_fanout_violation_count]
set line [format "CORNER=%s setup_ws=%.4f setup_tns=%.4f hold_ws=%.4f hold_tns=%.4f max_slew=%d max_cap=%d max_fanout=%d" \
              $corner $sws $stns $hws $htns $nslew $ncap $nfan]
set fh [open $out/summary.txt w]; puts $fh $line; close $fh
puts $line
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
report_tns -max -digits 4
report_tns -min -digits 4
