# synth.tcl - Yosys synthesis to sky130_fd_sc_hd (tt corner) for STA, LEC and pre-layout GLS.
# Called by the Makefile:  TOP=... LIB=... DONT_USE=<file|empty> OUT=<dir> SRCS="..." yosys -c synth.tcl
# Outputs in $OUT: <TOP>.v (netlist), stat.rpt (cells, area), latch.rpt, check.rpt.
#
# This netlist is not the layout handoff: LibreLane synthesises again with its own ABC script.
# Order follows docs/sta/STA_toi_uu_DC_ICC.md: explicit link and checks first, stop on any error.
yosys -import

set top   $::env(TOP)
set lib   $::env(LIB)
set out   $::env(OUT)
set srcs  $::env(SRCS)
set du_args {}
if {[info exists ::env(DONT_USE)] && $::env(DONT_USE) ne ""} {
    set fh [open $::env(DONT_USE) r]
    foreach c [split [read $fh] "\n"] {
        set c [string trim $c]
        if {$c ne ""} { lappend du_args -dont_use $c }
    }
    close $fh
}
file mkdir $out
puts "synth.tcl: TOP=$top LIB=$lib dont_use=[expr {[llength $du_args] / 2}] cells"

# ---- read and link -------------------------------------------------------------------------------
read_liberty -lib $lib              ;# cells as blackboxes with pin directions
read_verilog {*}$srcs               ;# no -sv: rtl/ must stay Verilog-2001 (CLAUDE.md)
hierarchy -check -top $top          ;# explicit link: a missing module is an error, not a warning

# ---- pre-synthesis checks (gate G2) -----------------------------------------------------------
proc
tee -o $out/latch.rpt select -list t:\$dlatch t:\$adlatch t:\$dlatchsr
select -assert-none t:\$dlatch t:\$adlatch t:\$dlatchsr   ;# REQ-RTL-03: 0 latches
tee -o $out/check.rpt check -assert                         ;# undriven nets, multiple drivers

# ---- synthesis ------------------------------------------------------------------------------------
# Flatten = ungroup everything; register names keep their hierarchy path, so eqy can match them.
# No delay target for ABC: setup slack is about 50 % of the period, area is the scarce resource
# in a 1x1 tile (DC rule: use timing-driven options only for timing-critical designs).
synth -top $top -flatten
dfflibmap -liberty $lib {*}$du_args
abc -liberty $lib {*}$du_args
setundef -zero
opt_clean -purge
# One tie cell per constant bit (no -singleton): a shared tie net would drive several ports,
# and Yosys writes that as an assign statement.
hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
opt_clean

# ---- post-synthesis checks --------------------------------------------------------------------
check -assert
select -assert-none t:\$* t:\$scopeinfo %d                  ;# every cell mapped to the library
tee -o $out/stat.rpt stat -liberty $lib
write_verilog -noattr -noexpr -nohex -nodec $out/$top.v
