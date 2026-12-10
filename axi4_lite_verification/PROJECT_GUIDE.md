# AXI4-Lite Slave Verification Project Guide

## 1. Project Overview

This project implements and verifies a memory-mapped AXI4-Lite slave
register interface using synthesizable SystemVerilog RTL and multiple
verification approaches.

The design provides:
- A 32-bit AXI4-Lite address interface.
- A 32-bit data interface.
- Sixteen 32-bit memory-mapped registers.
- Independent read and write transaction paths.
- Byte-level write enables through WSTRB.
- OKAY and SLVERR response generation.
- Active-low asynchronous reset.

The verification environment includes:
- An original directed and stress RTL testbench.
- A class-based SystemVerilog verification environment.
- A transaction monitor and scoreboard.
- Functional coverage collection and aggregation.
- A procedural protocol checker.
- SystemVerilog Assertions (SVA).
- Automated regression and build targets.

The class-based environment is not a UVM implementation.

## 2. Design Configuration

| Parameter | Configuration |
|---|---|
| Protocol | AXI4-Lite |
| Address width | 32 bits |
| Data width | 32 bits |
| Register count | 16 |
| Register width | 32 bits |
| Register address range | 0x00–0x3C |
| Register spacing | 4 bytes |
| Clock | Single clock |
| Reset | Active-low asynchronous |
| Outstanding reads | One |
| Outstanding writes | One |

### Register map

| Register | Address | Access | Reset value |
|---|---:|---|---:|
| REG0 | 0x00 | RW | 0 |
| REG1 | 0x04 | RW | 0 |
| REG2 | 0x08 | RW | 0 |
| REG3 | 0x0C | RW | 0 |
| REG4 | 0x10 | RW | 0 |
| REG5 | 0x14 | RW | 0 |
| REG6 | 0x18 | RW | 0 |
| REG7 | 0x1C | RW | 0 |
| REG8 | 0x20 | RW | 0 |
| REG9 | 0x24 | RW | 0 |
| REG10 | 0x28 | RW | 0 |
| REG11 | 0x2C | RW | 0 |
| REG12 | 0x30 | RW | 0 |
| REG13 | 0x34 | RW | 0 |
| REG14 | 0x38 | RW | 0 |
| REG15 | 0x3C | RW | 0 |

All other addresses and all unaligned accesses are invalid.

### Write strobe behavior

Each WSTRB bit controls one byte lane:

- WSTRB[0] controls WDATA[7:0].
- WSTRB[1] controls WDATA[15:8].
- WSTRB[2] controls WDATA[23:16].
- WSTRB[3] controls WDATA[31:24].

A zero WSTRB on a valid address performs no register modification.

### Response behavior

| Condition | Response |
|---|---|
| Valid access | OKAY (2'b00) |
| Invalid address | SLVERR (2'b10) |
| Unaligned address | SLVERR (2'b10) |

The IP does not generate EXOKAY or DECERR. Invalid writes must not modify
register contents. AWPROT and ARPROT are present on the interface but
are ignored by this implementation.

## 3. RTL Architecture

### Module hierarchy

```text
axi4_lite_slave
├── axi_lite_write_ctrl
├── axi_lite_read_ctrl
└── axi_lite_register_bank
```

### RTL source files

| File | Responsibility |
|---|---|
| `rtl/axi_lite/axi4_lite_slave.sv` | Top-level AXI4-Lite slave |
| `rtl/axi_lite/axi_lite_write_ctrl.sv` | Write address/data acceptance and B response |
| `rtl/axi_lite/axi_lite_read_ctrl.sv` | Read address acceptance and R response |
| `rtl/register_bank/axi_lite_register_bank.sv` | Sixteen-register storage and byte writes |

### Write path

1. AW address and W data are accepted independently.
2. The write controller buffers one address and one data item.
3. A write is executed after both have been captured.
4. Address alignment and range are checked.
5. A valid write updates the selected register using WSTRB.
6. The controller generates OKAY or SLVERR.
7. BVALID and BRESP remain stable until BREADY accepts the response.

### Read path

1. The read controller accepts an AR address.
2. The address is checked for alignment and range.
3. Register data or an error response is captured.
4. RVALID is asserted.
5. RVALID, RDATA and RRESP remain stable until RREADY accepts the response.

### Concurrency and reset

Read and write transactions operate independently, with one outstanding
transaction supported in each direction.

A read accepted on the same rising edge as a write commit to the same
register returns the old register value. A subsequent read returns the
updated value.

ARESETn is active-low and asynchronous. Reset clears register contents
and transaction state, and deasserts response VALID signals.

For further details, see:
- `docs/architecture/rtl_architecture.md`
- `docs/specification/axi4_lite_spec.md`

## 4. Project Structure

```text
.
├── assertions/
│   ├── axi_protocol_sva.sv
│   └── tb_axi_protocol_sva.sv
├── docs/
│   ├── architecture/
│   │   └── rtl_architecture.md
│   ├── specification/
│   │   └── axi4_lite_spec.md
│   └── verification_plan/
│       └── verification_plan.md
├── filelists/
│   ├── class_tb.f
│   ├── interface_tb.f
│   ├── protocol_checker.f
│   ├── register_bank_tb.f
│   ├── rtl.f
│   ├── rtl_tb.f
│   ├── sva.f
│   └── transaction_tb.f
├── rtl/
│   ├── axi_lite/
│   │   ├── axi4_lite_slave.sv
│   │   ├── axi_lite_read_ctrl.sv
│   │   └── axi_lite_write_ctrl.sv
│   └── register_bank/
│       └── axi_lite_register_bank.sv
├── scripts/
│   └── coverage/
│       └── aggregate_coverage.py
├── tb/
│   ├── axi_lite/
│   │   └── tb_axi4_lite_slave.sv
│   └── register_bank/
│       └── tb_axi_lite_register_bank.sv
├── tb_systemverilog/
│   ├── agents/
│   ├── environment/
│   └── tests/
├── Makefile
├── run_regression.sh
└── README.md
```

Generated build products are placed under `build/` and `obj_dir/`.
Regression logs and reports are written to timestamped directories under
`logs/`. These generated directories are ignored by Git.

## 5. Verification Environment

### 5.1 Original RTL testbench

File: `tb/axi_lite/tb_axi4_lite_slave.sv`

The original RTL testbench contains 37 directed, randomized, reset,
backpressure, concurrency and stress tests.

Additional tests include:
- Test 34: Independent AW/W channels with long delays.
- Test 35: Long-duration B and R response backpressure.
- Test 36: Read-address backpressure while a previous read response is pending.
- Test 37: Reset while a read-address request is stalled.

Latest integrated result:
- 37 tests.
- 1,065 passing checks.
- `ALL TESTS PASSED`.

The regression checks the simulator exit status, the pass banner and
the expected check count.

### 5.2 Class-based SystemVerilog environment

Location: `tb_systemverilog/`

Main components:
- `agents/axi_transaction.sv`: transaction representation.
- `agents/axi_generator.sv`: transaction generation.
- `agents/axi_driver.sv`: DUT stimulus.
- `agents/axi_monitor.sv`: transaction observation.
- `environment/axi_scoreboard.sv`: expected-versus-actual checking.
- `environment/axi_coverage.sv`: functional coverage.
- `environment/axi_env.sv`: environment integration.
- `tests/`: test classes and top-level testbench.

The regression runs 19 test modes:

1. WRITE
2. READ
3. SEQUENCE
4. RANDOM
5. STROBE
6. BACKPRESSURE
7. RESET
8. RANDOM_BACKPRESSURE
9. BOUNDARY
10. RANDOM_STROBE
11. CONCURRENT
12. CONCURRENT_RESET
13. CHANNEL_ORDER
14. WRITE_STRESS
15. RANDOM_STRESS
16. BACKPRESSURE_STRESS
17. RESET_STRESS
18. RANDOM_STROBE_STRESS
19. CONCURRENT_STRESS

Latest integrated result:
- 19/19 tests passed.
- 420 completed transactions.
- 70/70 implemented functional coverage bins hit.
- 100.00% of the defined coverage model.

#### CONCURRENT_RESET accounting

CONCURRENT_RESET creates pending read and write responses, holds the
response-ready signals low and asserts reset before either response is
accepted.

The monitor counts completed response handshakes. Reset-cancelled
transactions therefore do not contribute completed transactions to
the scoreboard or functional coverage. The test separately checks
that BVALID and RVALID are cleared and response outputs return to
their reset values.

### 5.3 Procedural protocol checker

Files:
- `tb_systemverilog/agents/axi_interface.sv`
- `tb_systemverilog/tests/tb_protocol_checker.sv`

The procedural checker covers:
- Unknown VALID and READY signals.
- Unknown payload values when VALID is asserted.
- Payload stability while VALID is asserted and READY is low.
- AW, W, B, AR and R channel stall behavior.

Test results:
- 20 negative tests expect protocol violations to be detected.
- 5 positive tests exercise legal backpressure.
- 25/25 tests passed using Icarus Verilog.

These are procedural checks, not SVA properties.

### 5.4 SystemVerilog Assertions

Files:
- `assertions/axi_protocol_sva.sv`
- `assertions/tb_axi_protocol_sva.sv`

The SVA checker verifies VALID and payload stability under backpressure
for all five channels: AW, W, B, AR and R.

Test results:
- 1 positive test exercises legal backpressure on all five channels.
- 5 negative tests deliberately violate one channel at a time.
- 6/6 tests behaved as expected.

Negative tests intentionally trigger assertion failures. The test
harness treats the expected channel-specific assertion message and
nonzero simulator exit as successful detection.

### 5.5 Standalone register-bank testbench

File: `tb/register_bank/tb_axi_lite_register_bank.sv`

This standalone testbench exercises register-bank behavior, including
reset values, full-word writes, byte writes, invalid and unaligned
addresses, and simultaneous read/write behavior.

It is built and run separately from the integrated `run_regression.sh`
flow using `make test-register-bank`.

## 6. Functional Coverage

Implementation: `tb_systemverilog/environment/axi_coverage.sv`

The implemented coverage model tracks:
- READ and WRITE operations.
- Valid, unaligned and out-of-range addresses.
- Operation-by-address cross coverage.
- All 16 WSTRB values.
- Four individual byte lanes.
- WSTRB-by-byte-lane cross coverage.
- Read and write response types.

Latest aggregate result:
- Tests aggregated: 19/19.
- Completed transactions: 420.
- Implemented bins: 70/70.
- Coverage: 100.00%.
- Uncovered bins: None.

Coverage closure applies to the bins currently implemented in this
coverage model. It does not prove that every possible protocol scenario
or specification requirement has been verified.

## 7. Build and Test Instructions

Run all commands from the project root.

### Prerequisites

The build flow uses:
- GNU Make
- Bash
- Verilator
- Icarus Verilog (`iverilog` and `vvp`)
- Python 3

The regression script and coverage aggregation script use the installed
Python and shell tools available in the environment.

### Display available targets

```bash
make help
```

### Compile all testbenches

```bash
make build
```

This compiles the class-based testbench, procedural protocol checker,
SVA testbench, original RTL testbench and standalone register-bank
testbench. It does not run all simulations.

### Run the complete integrated regression

```bash
make regression
```

This invokes `run_regression.sh`. It runs:
1. Class-based testbench compilation.
2. All 19 class-based test modes.
3. Functional coverage aggregation.
4. Procedural protocol checker compilation and 25 tests.
5. SVA compilation and 6 tests.
6. Original RTL testbench and its 1,065 checks.
7. Final result and report generation.

The integrated regression's final status is PASS only when its required
stages satisfy their checks.

### Run individual targets

| Command | Purpose |
|---|---|
| `make lint` | Lint the RTL using Verilator |
| `make test-class` | Run the default class-based WRITE test |
| `make test-protocol` | Run 20 negative and 5 positive protocol tests |
| `make test-sva` | Run 1 positive and 5 negative SVA tests |
| `make test-rtl` | Run the original RTL testbench |
| `make test-register-bank` | Run the standalone register-bank testbench |

Note: `make test-class` runs only the default WRITE test. Use
`make regression` to run all 19 class-based test modes and aggregate
functional coverage.

### Clean generated outputs

```bash
make clean
```

Removes `obj_dir/` and `build/`.

```bash
make clean-logs
```

Removes the generated `logs/` directory.

```bash
make clean-all
```

Removes build artifacts and regression logs. Preserve or copy any
regression results that you need before running this command.

## 8. Filelist Organization

The `.f` files centralize source lists and include directories for
simulator commands.

| Filelist | Purpose |
|---|---|
| `filelists/rtl.f` | Synthesizable RTL sources |
| `filelists/rtl_tb.f` | RTL plus original RTL testbench |
| `filelists/register_bank_tb.f` | Register bank plus standalone testbench |
| `filelists/class_tb.f` | Class-based testbench entry point |
| `filelists/protocol_checker.f` | Procedural protocol checker testbench |
| `filelists/sva.f` | SVA properties and SVA testbench |
| `filelists/interface_tb.f` | Standalone interface testbench |
| `filelists/transaction_tb.f` | Standalone transaction testbench |

The class-based testbench includes its supporting class files through
its top-level source. Those included files should not also be listed
as independent compilation units in `class_tb.f`.

## 9. Regression Results and Logs

Each execution of `run_regression.sh` creates a timestamped directory:

```text
logs/
└── regression_YYYYMMDD_HHMMSS/
```

Important outputs include:
- `summary.txt`: stage-by-stage and final regression status.
- `coverage_summary.txt`: aggregate coverage result.
- `coverage_summary.csv`: aggregate coverage data.
- `regression.log`: complete regression log.
- Individual compile and test logs.
- Per-test coverage CSV files.

To inspect the newest regression:

```bash
latest_run=$(find logs -maxdepth 1 -type d -name 'regression_*' | sort | tail -n 1)

cat "$latest_run/summary.txt"
cat "$latest_run/coverage_summary.txt"
```

To find the final result:

```bash
grep -E 'Final Result:|COVERAGE COMPLETE' \
    "$latest_run/summary.txt" \
    "$latest_run/coverage_summary.txt"
```

## 10. Latest Verified Project Status

Integrated regression directory:
`logs/regression_20261210_222705`

| Verification stage | Latest result |
|---|---:|
| Class-based regression | 19/19 PASS |
| Completed transactions | 420 |
| Functional coverage | 70/70 bins (100%) |
| Procedural protocol checker | 25/25 PASS |
| SVA tests | 6/6 PASS |
| Original RTL testbench | 1,065 checks PASS |
| Integrated regression | PASS |

RTL lint using Verilator 5.032 completed without reported warnings
or errors.

The standalone register-bank testbench passed when run separately.
The Makefile build and individual test targets were also exercised.

## 11. Scope and Limitations

- The class-based environment is not UVM.
- The functional coverage percentage describes only the implemented
  70-bin coverage model.
- The SVA checks in this project focus on channel VALID/payload
  stability during backpressure. They are not a complete formal
  specification of every AXI4-Lite protocol rule.
- The procedural checker provides additional unknown-signal and
  channel-stability checks.
- AWPROT and ARPROT are not used for access control.
- EXOKAY and DECERR responses are not generated.
- Formal verification and formal sign-off have not been claimed.
- Cocotb-based verification is not implemented.

The project has passed its documented integrated simulation and
coverage regression. Any broader compliance claim or formal sign-off
requires a separately defined review and acceptance process.

## 12. Reference Documents

- `README.md` — Short project entry point.
- `docs/specification/axi4_lite_spec.md` — Initial design specification.
- `docs/architecture/rtl_architecture.md` — RTL module architecture.
- `docs/verification_plan/verification_plan.md` — Requirement traceability,
  verification plan, coverage and verification assessment.
