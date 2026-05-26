PYTHON ?= python3

TOOL_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
SRC_DIR := $(TOOL_DIR)src
BUILD_DIR := $(TOOL_DIR)build
OUT_DIR := $(TOOL_DIR)out
TOOL := $(SRC_DIR)/convert.py

COMMAND_GOALS := $(filter-out run help clean clean-out test,$(MAKECMDGOALS))

.DEFAULT_GOAL := run
.PHONY: run help clean clean-out test $(COMMAND_GOALS)

run:
	@if [ -n "$(FILE)" ]; then \
		$(PYTHON) $(TOOL) "$(FILE)" --build-dir "$(BUILD_DIR)" --out-dir "$(OUT_DIR)"; \
	else \
		$(MAKE) --no-print-directory help; \
	fi

$(COMMAND_GOALS):
	@$(PYTHON) $(TOOL) "$@" --build-dir "$(BUILD_DIR)" --out-dir "$(OUT_DIR)"

help:
	@echo "用法:"
	@echo "  make path/to/program.S      # 汇编 -> asmcoe/out/program.coe"
	@echo "  make path/to/program.coe    # COE  -> asmcoe/out/program.S"
	@echo "  make FILE=path/to/program.S # 也可以显式传 FILE"
	@echo ""
	@echo "可选环境变量:"
	@echo "  RISCV_PREFIX=riscv64-unknown-elf-"
	@echo "  ASFLAGS='-march=rv32i -mabi=ilp32'"
	@echo "  OBJDUMP_ARCH=riscv:rv32"

test:
	@$(PYTHON) -m unittest discover -s "$(SRC_DIR)" -p "test_*.py"

clean:
	rm -rf "$(BUILD_DIR)"/*

clean-out:
	rm -rf "$(OUT_DIR)"/*
