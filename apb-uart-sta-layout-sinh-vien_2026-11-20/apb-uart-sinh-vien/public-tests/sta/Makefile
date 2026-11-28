# public-tests/sta/Makefile — tổng hợp Yosys và STA trước P&R bằng OpenSTA cho wrapper Tiny Tapeout của đội.
#   make synth TOP=tt_um_<đội> SRCS="$(ls ../../src/*.v)"    netlist → out/<TOP>.v, bảng ô → out/<TOP>.stat.txt
#   make sta   TOP=tt_um_<đội> CORNER=tt|ss|ff                báo cáo → out/<CORNER>/
#   make all   TOP=tt_um_<đội> SRCS="..."                     synth rồi sta ở 3 corner
# Biến: PDK_ROOT (thư mục chứa sky130A/, cài bằng ciel hoặc volare), YOSYS, STA (lệnh yosys, sta).
SHELL    := /bin/bash
PDK_ROOT ?= $(HOME)/.ciel
SKY130A  ?= $(PDK_ROOT)/sky130A
PDK_HD   := $(SKY130A)/libs.ref/sky130_fd_sc_hd
DU_DIR   := $(SKY130A)/libs.tech/openlane/sky130_fd_sc_hd
LIB_tt   := $(PDK_HD)/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
LIB_ss   := $(PDK_HD)/lib/sky130_fd_sc_hd__ss_100C_1v60.lib
LIB_ff   := $(PDK_HD)/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib
YOSYS    ?= yosys
STA      ?= sta
TOP      ?=
SRCS     ?=
CORNER   ?= ss
SDC      ?= tt_wrapper.sdc
NL        = out/$(TOP).v

.PHONY: synth sta all clean

out/dont_use.txt: $(DU_DIR)/no_synth.cells $(DU_DIR)/drc_exclude.cells
	@mkdir -p out
	cat $^ | sed -E 's/#.*//; s/[[:space:]]+//g' | grep -v '^$$' | LC_ALL=C sort -u > $@
	@echo "dont_use: $$(wc -l < $@) ô (no_synth.cells và drc_exclude.cells của PDK, như LibreLane)"

synth: out/dont_use.txt
	@test -n "$(TOP)" || { echo "thiếu TOP=tt_um_<đội>"; exit 2; }
	@test -n "$(SRCS)" || { echo "thiếu SRCS=\"<các tệp RTL>\""; exit 2; }
	TOP=$(TOP) LIB=$(LIB_tt) DONT_USE=$(abspath out/dont_use.txt) OUT_V=$(NL) SRCS="$(SRCS)" \
	  $(YOSYS) -q -l out/synth_$(TOP).log -c synth.tcl
	@grep -E "Chip area|cells$$" out/$(TOP).stat.txt | tail -2

sta:
	@test -n "$(TOP)" || { echo "thiếu TOP=tt_um_<đội>"; exit 2; }
	@test -f $(NL) || { echo "chưa có $(NL): chạy make synth trước"; exit 2; }
	@test -n "$(LIB_$(CORNER))" || { echo "CORNER phải là tt, ss hoặc ff"; exit 2; }
	CORNER=$(CORNER) LIB=$(LIB_$(CORNER)) NETLIST=$(NL) SDC=$(SDC) OUT=out/$(CORNER) TOP=$(TOP) \
	  $(STA) -no_splash -exit sta.tcl > out/sta_$(CORNER).log 2>&1
	@cat out/$(CORNER)/summary.txt

all: synth
	@for c in tt ss ff; do $(MAKE) --no-print-directory sta TOP=$(TOP) CORNER=$$c || exit 1; done

clean:
	rm -rf out
