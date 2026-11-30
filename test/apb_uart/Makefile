SIM ?= icarus
ICARUS_BIN_DIR := /usr/bin
TOPLEVEL_LANG := verilog
COCOTB_TOPLEVEL := apb_uart
COCOTB_TEST_MODULES := test_public
VERILOG_SOURCES := $(addprefix $(abspath ../../src)/,sync_2ff.v baud_gen.v uart_tx.v uart_rx.v uart_regs.v apb_uart_core.v apb_uart.v)
ifneq ($(RANDOM_SEED),)
export COCOTB_RANDOM_SEED := $(RANDOM_SEED)
endif
include $(shell cocotb-config --makefiles)/Makefile.sim
