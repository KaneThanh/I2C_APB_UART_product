# synth.tcl — tổng hợp Yosys sang thư viện sky130_fd_sc_hd (corner tt), flatten, loại trừ các ô dont_use như LibreLane.
# Gọi từ Makefile: TOP=… LIB=… DONT_USE=<tệp|rỗng> OUT_V=… SRCS="…" yosys -c synth.tcl
# Netlist ra: $OUT_V; bảng ô và diện tích: <OUT_V bỏ đuôi>.stat.txt.
# Netlist này gần với netlist Yosys trong LibreLane nhưng không trùng (LibreLane dùng script ABC riêng); số STA
# trước P&R chỉ để ước lượng, số chấm phần C lấy từ LibreLane sau route.
yosys -import

set top    $::env(TOP)
set lib    $::env(LIB)
set out_v  $::env(OUT_V)
set srcs   $::env(SRCS)
set du_args {}
if {[info exists ::env(DONT_USE)] && $::env(DONT_USE) ne ""} {
    set fh [open $::env(DONT_USE) r]
    foreach c [split [read $fh] "\n"] {
        set c [string trim $c]
        if {$c ne ""} { lappend du_args -dont_use $c }
    }
    close $fh
}
puts "synth.tcl: TOP=$top LIB=$lib dont_use=[expr {[llength $du_args] / 2}] ô"

# ô thư viện dạng blackbox (có hướng chân) để check -assert biết chân ra; write_verilog bỏ qua blackbox
read_liberty -lib $lib
read_verilog -sv {*}$srcs
hierarchy -check -top $top
synth -top $top -flatten
dfflibmap -liberty $lib {*}$du_args
abc -liberty $lib {*}$du_args
setundef -zero
opt_clean
hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
tee -o [file rootname $out_v].stat.txt stat -liberty $lib
check -assert
write_verilog -noattr -noexpr $out_v
