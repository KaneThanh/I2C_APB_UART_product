# =============================================================================
# flow_sta_layout/Makefile — tổng hợp Yosys, STA bằng OpenSTA, LEC, harden và sign-off cho APB-UART.
#
# Gộp từ hai nguồn; chỗ nào trùng thì theo bộ đề sinh viên:
#   - apb-uart-sta-layout-sinh-vien_2026-11-20/public-tests/sta/Makefile  (ƯU TIÊN: synth, sta, all, clean,
#     cách sinh dont_use, thư mục out/, tên netlist out/<TOP>.v, CORNER mặc định ss)
#   - flow/Makefile cũ của dự án (giữ ở old/Makefile.flow_cu): lint, sta_post, lec_syn, lec_pnr, harden,
#     metrics, regress, danh sách RTL của 2 top
#
# Chạy trong thư mục này, hoặc từ gốc repo: make -C flow_sta_layout <đích>
#   make synth    [TOP=…] [SRCS="…"]          netlist → out/<TOP>.v, bảng ô → out/<TOP>.stat.txt
#   make sta      [TOP=…] [CORNER=tt|ss|ff]   báo cáo → out/<CORNER>/  (mặc định CORNER=ss)
#   make all      [TOP=…]                     synth rồi sta ở 3 corner
#   make lint                                 Verilator lint cả 2 top
#   make lec_syn  [TOP=…]                     LEC RTL ↔ netlist Yosys
#   make sta_post [TOP=…]                     STA sau route (netlist + SPEF của LibreLane), corner ss và ff
#   make lec_pnr  [TOP=…]                     LEC RTL ↔ netlist sau route
#   make harden | metrics | regress | clean
#
# TOP mặc định tt_um_hust_apb_uart (wrapper Tiny Tapeout). TOP=apb_uart: top APB, không tape-out.
# Biến: PDK_ROOT (thư mục chứa sky130A/, cài bằng ciel hoặc volare), YOSYS, STA, VERILATOR.
# Môi trường: nix-shell của LibreLane 3.0.14.
# =============================================================================
SHELL     := /bin/bash
ROOT      := $(abspath ..)
PDK_ROOT  ?= $(HOME)/.ciel
PDK       ?= sky130A
SKY130A   ?= $(PDK_ROOT)/$(PDK)
PDK_HD    := $(SKY130A)/libs.ref/sky130_fd_sc_hd
DU_DIR    := $(SKY130A)/libs.tech/openlane/sky130_fd_sc_hd
LIB_tt    := $(PDK_HD)/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
LIB_ss    := $(PDK_HD)/lib/sky130_fd_sc_hd__ss_100C_1v60.lib
LIB_ff    := $(PDK_HD)/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib
YOSYS     ?= yosys
STA       ?= sta
VERILATOR ?= verilator

# ---- RTL của dự án ----------------------------------------------------------
CORE_SRC  := $(addprefix $(ROOT)/rtl/,sync_2ff.v baud_gen.v uart_tx.v uart_rx.v uart_regs.v apb_uart_core.v)
APB_SRC   := $(CORE_SRC) $(ROOT)/rtl/apb_uart.v
TT_SRC    := $(CORE_SRC) $(ROOT)/rtl/spi2apb.v $(ROOT)/rtl/tt_um_hust_apb_uart.v

# ---- Biến kiểu bộ đề sinh viên, mặc định theo dự án -------------------------
TOP       ?= tt_um_hust_apb_uart
ifeq ($(TOP),apb_uart)
SRCS      ?= $(APB_SRC)
SDC       ?= constraints/apb_uart.sdc
else
SRCS      ?= $(TT_SRC)
SDC       ?= constraints/tt_wrapper.sdc
endif
CORNER    ?= ss
NL         = out/$(TOP).v

# ---- Sau route (LibreLane) --------------------------------------------------
RUN       ?= $(ROOT)/runs/wokwi
PNR_NL    ?= $(RUN)/final/nl/$(TOP).nl.v
SPEF      ?= $(RUN)/final/spef/nom/$(TOP).nom.spef
SDC_POST  ?= $(SDC)

export PDK_ROOT PDK

.PHONY: synth sta all sta_pre lint lec_syn sta_post lec_pnr harden metrics regress clean

# ---- Tổng hợp và STA trước P&R (theo bộ đề sinh viên) -----------------------
out/dont_use.txt: $(DU_DIR)/no_synth.cells $(DU_DIR)/drc_exclude.cells
	@mkdir -p out
	cat $^ | sed -E 's/#.*//; s/[[:space:]]+//g' | grep -v '^$$' | LC_ALL=C sort -u > $@
	@echo "dont_use: $$(wc -l < $@) ô (no_synth.cells và drc_exclude.cells của PDK, như LibreLane)"

synth: out/dont_use.txt
	@test -n "$(TOP)" || { echo "thiếu TOP=<tên top>"; exit 2; }
	@test -n "$(SRCS)" || { echo "thiếu SRCS=\"<các tệp RTL>\""; exit 2; }
	TOP=$(TOP) LIB=$(LIB_tt) DONT_USE=$(abspath out/dont_use.txt) OUT_V=$(NL) SRCS="$(SRCS)" \
	  $(YOSYS) -q -l out/synth_$(TOP).log -c synth/synth.tcl
	@grep -E "Chip area|cells$$" out/$(TOP).stat.txt | tail -2

sta:
	@test -n "$(TOP)" || { echo "thiếu TOP=<tên top>"; exit 2; }
	@test -f $(NL) || { echo "chưa có $(NL): chạy make synth trước"; exit 2; }
	@test -n "$(LIB_$(CORNER))" || { echo "CORNER phải là tt, ss hoặc ff"; exit 2; }
	CORNER=$(CORNER) LIB=$(LIB_$(CORNER)) NETLIST=$(NL) SDC=$(SDC) OUT=out/$(CORNER) TOP=$(TOP) \
	  $(STA) -no_splash -exit sta/sta.tcl > out/sta_$(CORNER).log 2>&1
	@cat out/$(CORNER)/summary.txt

all: synth
	@for c in tt ss ff; do $(MAKE) --no-print-directory sta TOP=$(TOP) CORNER=$$c || exit 1; done

# tên đích cũ của dự án, giữ để lệnh cũ vẫn chạy
sta_pre: all

# ---- Các bước còn lại (từ Makefile cũ của dự án) ----------------------------
lint:
	@mkdir -p out/lint
	$(VERILATOR) --lint-only -Wall --top-module apb_uart $(APB_SRC) 2>&1 | tee out/lint/apb_uart.log
	$(VERILATOR) --lint-only -Wall --top-module tt_um_hust_apb_uart $(TT_SRC) 2>&1 | tee out/lint/tt_um.log
	@! grep -h "%Warning\|%Error" out/lint/*.log && echo "LINT PASS: 0 %Warning"

lec_syn: synth
	bash lec/run_eqy.sh $(TOP) $(NL) out/lec/$(TOP)_syn $(SRCS)

# STA sau route: netlist + SPEF, clock propagated (OPENLANE_SDC_IDEAL_CLOCKS=0). LibreLane đã tự chạy
# STA 9 corner; đích này để kiểm tra chéo hoặc lấy báo cáo đường đi theo ý mình.
sta_post:
	@test -f $(PNR_NL) || { echo "chưa có $(PNR_NL): chạy LibreLane/harden trước"; exit 2; }
	@mkdir -p out
	@for c in ss ff; do \
	  case $$c in ss) lib=$(LIB_ss);; ff) lib=$(LIB_ff);; esac; \
	  TOP=$(TOP) NETLIST=$(PNR_NL) SDC=$(SDC_POST) LIB=$$lib CORNER=$${c}_post OUT=out/$${c}_post \
	  OPENLANE_SDC_IDEAL_CLOCKS=0 SPEF=$(SPEF) \
	    $(STA) -no_splash -exit sta/sta_post.tcl > out/sta_$${c}_post.log 2>&1 || exit 1; \
	  echo "== out/$${c}_post/summary.rpt"; cat out/$${c}_post/summary.rpt; \
	done

lec_pnr:
	bash lec/run_eqy.sh $(TOP) $(PNR_NL) out/lec/$(TOP)_pnr $(SRCS)

# Harden giống GitHub Actions của Tiny Tapeout.
# Cần tt-support-tools ở $(ROOT)/tt (git clone -b ttsky26e https://github.com/TinyTapeout/tt-support-tools tt)
harden:
	cd $(ROOT) && ./tt/tt_tool.py --create-user-config && ./tt/tt_tool.py --harden --no-docker

metrics:
	@mkdir -p out
	python3 signoff/collect_metrics.py $(RUN) --md out/metrics.md

# vòng hồi quy sau mỗi lần sửa RTL
regress: lint synth lec_syn harden metrics

clean:
	rm -rf out
