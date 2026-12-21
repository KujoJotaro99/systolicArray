# Makefile
SIM ?= verilator
TOPLEVEL_LANG = verilog

VERILOG_SOURCES = $(PWD)/rtl/pe.sv $(PWD)/rtl/systolic_array.sv
COCOTB_TOPLEVEL = systolic_array
COCOTB_TEST_MODULES = helper

export PYTHONPATH := $(PWD)/py:$(PYTHONPATH)
EXTRA_ARGS += -GWIDTH_P=9 -GROWS_P=9 -GCOLS_P=2

include $(shell cocotb-config --makefiles)/Makefile.sim
