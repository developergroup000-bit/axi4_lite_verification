# AXI4-Lite Verification Plan

## 1. Objective

Verify the AXI4-Lite slave register interface against the project specification.

The verification environment includes:
- An original directed and stress SystemVerilog testbench.
- A class-based SystemVerilog verification environment.
- A transaction monitor and reference-model scoreboard.
- Functional coverage collection and aggregation.
- A procedural AXI protocol checker.

This environment is class-based SystemVerilog; it is not a UVM implementation.

## 2. DUT Configuration

| Parameter | Configuration |
|---|---:|
| Address width | 32 bits |
| Data width | 32 bits |
| Number of registers | 16 |
| Register address range | 0x00–0x3C |
| Address alignment | 4 bytes |
| Reset | Active-low asynchronous |
| Clock | Single clock |

## 3. Requirement-to-Test Traceability

| ID | Requirement | Verification evidence | Status |
|---|---|---|---|
| REQ-01 | Reset clears register values | Original RTL Test 1; Test 33; Test 37 | Tested |
| REQ-02 | Basic register reads and writes | Original RTL Test 2; class-based WRITE and READ | Tested |
| REQ-03 | AW and W channels are independently accepted | Original RTL Tests 3, 4 and 34 | Tested |
| REQ-04 | Byte strobes update selected byte lanes only | Original RTL Tests 5, 19, 20 and 31; class-based STROBE and RANDOM_STROBE_STRESS | Tested |
| REQ-05 | Write response is generated after address and data acceptance | Original RTL Tests 3, 4, 11 and 34; class-based WRITE and SEQUENCE | Tested |
| REQ-06 | Read response is generated for accepted read requests | Original RTL Tests 2, 12 and 21; class-based READ and RANDOM | Tested |
| REQ-07 | Only one outstanding read and write transaction per direction | Original RTL Tests 11, 12 and 36 | Tested |
| REQ-08 | Read and write channels operate independently | Original RTL Tests 9, 10, 24, 25 and 26; class-based CONCURRENT and CONCURRENT_STRESS | Tested |
| REQ-09 | Response payload remains stable under backpressure | Original RTL Tests 7, 8, 17 and 35; protocol checker stability tests | Tested |
| REQ-10 | Invalid and unaligned addresses return SLVERR | Original RTL Tests 6, 22 and 28; class-based BOUNDARY | Tested |
| REQ-11 | Invalid writes do not modify valid registers | Original RTL Tests 6, 22 and 28; class-based BOUNDARY | Tested |
| REQ-12 | Zero WSTRB does not modify register contents | Original RTL Tests 15 and 19; class-based STROBE | Tested |
| REQ-13 | Reset clears pending response VALID signals | Original RTL Tests 16, 33 and 37; class-based RESET and CONCURRENT_RESET | Tested |
| REQ-14 | Interface recovers after reset | Original RTL Tests 32, 33 and 37; class-based RESET_STRESS | Tested |
| REQ-15 | All five AXI channels obey VALID/READY protocol stability | Procedural protocol checker tests, including legal backpressure tests | Procedurally checked |
| REQ-16 | Same-address read and write accepted on the same rising edge returns the old value; the subsequent read returns the new value | Original RTL Test 9 (explicit old-value and new-value checks) | Tested
| REQ-17 | Functional coverage reaches defined closure targets | Class-based coverage report and aggregate coverage script | 70/70 implemented bins hit |

## 4. Original RTL Testbench

Testbench:
`tb/axi_lite/tb_axi4_lite_slave.sv`

The original RTL testbench contains 37 directed, randomized and stress tests.

Additional tests added during verification:
- Test 34: Independent AW/W channels with long delays.
- Test 35: Long-duration B and R response backpressure.
- Test 36: Read-address backpressure while a previous read response is pending.
- Test 37: Reset while a read-address request is stalled.

Latest reported result:
- 37 tests executed.
- 1065 passing checks.
- No reported failing checks.
- Integrated into `run_regression.sh` as the original RTL testbench stage.
- The regression checks the simulator exit status, the `ALL TESTS PASSED` banner, and the expected check count.

## 5. Class-Based Verification Environment

The class-based environment contains:
- Transaction model.
- Driver.
- Monitor.
- Scoreboard and reference register model.
- Functional coverage collector.
- Base test and individual test classes.

The regression includes 19 test modes:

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

Latest recorded regression result:
- 19/19 tests passed.
- 420 completed transactions.
- 70/70 implemented coverage bins hit.
- No uncovered bins reported.

### CONCURRENT_RESET note

The CONCURRENT_RESET test holds BREADY and RREADY low, creates pending read and write responses, and asserts reset before either response is accepted.

The monitor records completed response handshakes, not cancelled transactions. Therefore, this test intentionally contributes zero completed transactions to the scoreboard and functional coverage.

The test separately checks that BVALID and RVALID are cleared and response outputs return to reset values.

## 6. Protocol Checker

Location:
`tb_systemverilog/agents/axi_interface.sv`

The procedural checker currently checks:
- Unknown VALID and READY signals.
- Unknown payload values when VALID is asserted.
- Payload stability while VALID is asserted and READY is low.
- AW, W, B, AR and R channel stall behavior.

Latest reported protocol checker result:
- 20 negative tests that expect protocol violations to be detected.
- 5 positive tests that exercise legal backpressure.
- 25/25 tests passed using Icarus Verilog.

Note: These are procedural checks, not SystemVerilog Assertions (SVA). A separate SVA checker is implemented in `assertions/axi_protocol_sva.sv`, with its testbench in `assertions/tb_axi_protocol_sva.sv`.

The SVA regression includes:
- One positive test for legal backpressure on all five channels.
- Five negative tests that deliberately violate AW, W, B, AR and R channel stability.
- Latest result: 6/6 tests passed.

## 7. Functional Coverage

Coverage implementation:
`tb_systemverilog/environment/axi_coverage.sv`

The implemented coverage model tracks:
- READ and WRITE operations.
- Valid, unaligned and out-of-range addresses.
- Operation-by-address cross coverage.
- All 16 WSTRB values.
- Four byte lanes.
- WSTRB-by-byte-lane cross coverage.
- READ and WRITE response types.

Latest recorded aggregate result:
- 70/70 implemented bins hit.
- 100% of the currently defined coverage model.

This result applies only to the implemented coverage model. It does not prove that every specification requirement or protocol scenario has been verified.

## 8. Known Gaps and Remaining Work

| ID | Item | Status |
|---|---|---|
| GAP-01 | Add dedicated SVA properties for AXI channel stability | Completed; 6/6 SVA tests passed |
| GAP-02 | Integrate the original RTL testbench into the main regression script | Completed; 1065 checks pass |
| GAP-03 | Run one final combined regression after integration | Completed; all verification stages passed |
| GAP-04 | Update README with the implemented design and verification status | Completed; README updated |
| GAP-05 | Review asynchronous reset checks, including immediate response clearing at reset assertion | Completed; AW-only, W-only, pending B/R, and register-bank reset checks passed |
| GAP-06 | Explain and retain the zero-transaction behavior of CONCURRENT_RESET in regression documentation | Documented |
| GAP-07 | Separate RTL design quality review | Not part of the current verification closure criteria |

## 9. Regression Closure Criteria

Verification closure requires:
1. Original RTL testbench passes.
2. All class-based regression tests pass.
3. Functional coverage meets the documented closure targets.
4. Protocol checker tests pass.
5. Dedicated SVA checks pass.
6. The main regression script runs all required verification suites.
7. Final logs and coverage reports are generated and reviewed.
8. Known limitations are documented.
9. README and verification documentation reflect the implemented verification environment and latest regression results.
10. Asynchronous reset behavior, including immediate response clearing at reset assertion, is reviewed.

## 10. Current Assessment

The project has substantial directed, randomized, stress, backpressure, reset, scoreboard and procedural protocol-checking evidence.

The latest combined regression (`logs/regression_20261210_212215`) reports:
- Original RTL testbench: 1065 passing checks.
- Class-based regression: 19/19 tests passed.
- Completed transactions: 420.
- Functional coverage: 70/70 implemented bins hit (100%).
- Procedural protocol checker: 25/25 tests passed.
- SVA checker: 6/6 tests passed.
- Final combined regression result: PASS.

The latest combined regression passes all five verification stages. The README update and asynchronous reset review are complete. Verification evidence is available for review; formal sign-off remains a separate project decision.

A separate RTL design quality review is not included in this verification assessment or its closure criteria.
