# AXI4-Lite Slave Verification Project

A 32-bit AXI4-Lite slave with a 16-register memory-mapped register bank,
implemented in synthesizable SystemVerilog and verified using directed,
randomized, stress, scoreboard, functional coverage, procedural protocol
checks and SystemVerilog Assertions.

## Latest Verification Status

- Class-based regression: 19/19 tests passed
- Completed transactions: 420
- Functional coverage: 70/70 implemented bins (100%)
- Procedural protocol checker: 25/25 tests passed
- SVA tests: 6/6 passed
- Original RTL testbench: 1,065 checks passed
- RTL lint: passed
- Integrated regression: PASS

## Quick Start

```bash
make help
make build
make regression
```

Run `make lint` for RTL lint. Use `make test-register-bank` to run the
standalone register-bank testbench.

Regression logs and reports are generated under `logs/`.

## Documentation

See **[PROJECT_GUIDE.md](PROJECT_GUIDE.md)** for the project architecture,
source tree, verification environment, build and test commands, regression
results, coverage details and limitations.

Reference documents:
- `docs/specification/axi4_lite_spec.md`
- `docs/architecture/rtl_architecture.md`
- `docs/verification_plan/verification_plan.md`
