SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c

VERILATOR := verilator
IVERILOG  := iverilog
VVP       := vvp

BUILD_DIR := build

CLASS_EXE := $(BUILD_DIR)/class_obj/Vtb_axi_driver
PROTOCOL_SIM := $(BUILD_DIR)/tb_protocol_checker.vvp
SVA_EXE := $(BUILD_DIR)/sva_obj/Vtb_axi_protocol_sva
RTL_TB_SIM := $(BUILD_DIR)/axi4_lite_tb.vvp
REG_BANK_SIM := $(BUILD_DIR)/register_bank_tb.vvp

.PHONY: help build regression lint
.PHONY: build-class build-protocol build-sva build-rtl build-register-bank
.PHONY: test-class test-protocol test-sva test-rtl test-register-bank
.PHONY: clean clean-logs clean-all

.DEFAULT_GOAL := help

help:
	@echo ""
	@echo "AXI4-Lite Verification Environment"
	@echo "=================================="
	@echo "make build                Compile all testbenches"
	@echo "make regression           Run complete verification regression"
	@echo "make test-class           Run default class-based test"
	@echo "make test-rtl             Run original RTL testbench"
	@echo "make test-register-bank   Run register-bank testbench"
	@echo "make test-protocol        Run 25 protocol-checker tests"
	@echo "make test-sva             Run 6 SVA tests"
	@echo "make lint                 Run RTL lint"
	@echo "make clean                Remove generated build artifacts"
	@echo "make clean-logs           Remove regression logs"
	@echo "make clean-all            Remove build artifacts and logs"
	@echo ""

build: build-class build-protocol build-sva build-rtl build-register-bank
	@echo "[PASS] All testbench compilations completed"

build-class:
	@mkdir -p $(BUILD_DIR)/class_obj
	$(VERILATOR) --binary --timing -Wall \
		--Mdir $(BUILD_DIR)/class_obj \
		--top-module tb_axi_driver \
		-f filelists/class_tb.f

build-protocol:
	@mkdir -p $(BUILD_DIR)
	$(IVERILOG) -g2012 \
		-s tb_protocol_checker \
		-o $(PROTOCOL_SIM) \
		-f filelists/protocol_checker.f

build-sva:
	@mkdir -p $(BUILD_DIR)/sva_obj
	$(VERILATOR) --binary --timing --assert -Wall -Wno-BLKSEQ \
		--Mdir $(BUILD_DIR)/sva_obj \
		--top-module tb_axi_protocol_sva \
		-f filelists/sva.f

build-rtl:
	@mkdir -p $(BUILD_DIR)
	$(IVERILOG) -g2012 \
		-s tb_axi4_lite_slave \
		-o $(RTL_TB_SIM) \
		-f filelists/rtl_tb.f

build-register-bank:
	@mkdir -p $(BUILD_DIR)
	$(IVERILOG) -g2012 \
		-s tb_axi_lite_register_bank \
		-o $(REG_BANK_SIM) \
		-f filelists/register_bank_tb.f

test-class: build-class
	$(CLASS_EXE)

test-rtl: build-rtl
	@$(VVP) $(RTL_TB_SIM) | tee $(BUILD_DIR)/rtl_tb.log
	@grep -Fq "ALL TESTS PASSED" $(BUILD_DIR)/rtl_tb.log
	@grep -Eq 'Total checks:[[:space:]]+1065' $(BUILD_DIR)/rtl_tb.log
	@echo "[PASS] Original RTL testbench: 1065 checks"

test-register-bank: build-register-bank
	$(VVP) $(REG_BANK_SIM)

test-protocol: build-protocol
	@set -e; \
	for test in $$(seq 1 20); do \
		log="$(BUILD_DIR)/protocol_negative_$$test.log"; \
		if $(VVP) $(PROTOCOL_SIM) +TEST=$$test > "$$log" 2>&1; then \
			echo "[FAIL] Protocol negative test $$test was not detected"; \
			cat "$$log"; \
			exit 1; \
		elif grep -Fq "[PROTOCOL ERROR]" "$$log"; then \
			echo "[PASS] Protocol negative test $$test"; \
		else \
			echo "[FAIL] Unexpected protocol test failure $$test"; \
			cat "$$log"; \
			exit 1; \
		fi; \
	done; \
	for test in $$(seq 21 25); do \
		log="$(BUILD_DIR)/protocol_positive_$$test.log"; \
		if $(VVP) $(PROTOCOL_SIM) +TEST=$$test > "$$log" 2>&1 && \
		   grep -Fq "[PASS] Legal backpressure handled without protocol error" "$$log"; then \
			echo "[PASS] Protocol positive test $$test"; \
		else \
			echo "[FAIL] Protocol positive test $$test"; \
			cat "$$log"; \
			exit 1; \
		fi; \
	done; \
	echo "[PASS] All 25 protocol-checker tests passed"

test-sva: build-sva
	@set -e; \
	log="$(BUILD_DIR)/sva_positive.log"; \
	if $(SVA_EXE) +TEST=POSITIVE > "$$log" 2>&1 && \
	   grep -Fq "[PASS] All five AXI channels handled legal backpressure" "$$log"; then \
		echo "[PASS] SVA positive test"; \
	else \
		echo "[FAIL] SVA positive test"; \
		cat "$$log"; \
		exit 1; \
	fi; \
	for channel in AW W B AR R; do \
		log="$(BUILD_DIR)/sva_negative_$$channel.log"; \
		if $(SVA_EXE) +TEST=$$channel > "$$log" 2>&1; then \
			echo "[FAIL] SVA $$channel violation was not detected"; \
			cat "$$log"; \
			exit 1; \
		elif grep -Fq "[SVA ERROR] $$channel channel stability violation" "$$log"; then \
			echo "[PASS] SVA negative test $$channel"; \
		else \
			echo "[FAIL] Unexpected SVA test failure $$channel"; \
			cat "$$log"; \
			exit 1; \
		fi; \
	done; \
	echo "[PASS] All 6 SVA tests passed"

regression:
	./run_regression.sh

lint:
	$(VERILATOR) --lint-only -Wall --top-module axi4_lite_slave -f filelists/rtl.f

clean:
	rm -rf obj_dir $(BUILD_DIR)
	@echo "[PASS] Generated build artifacts removed"

clean-logs:
	rm -rf logs
	@echo "[PASS] Regression logs removed"

clean-all: clean clean-logs
	@echo "[PASS] Build artifacts and regression logs removed"
