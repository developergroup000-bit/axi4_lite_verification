# AXI4-Lite Slave Specification

## 1. Overview

This document defines the initial requirements for the
AXI4-Lite slave IP.

## 2. Interface Configuration

| Parameter | Value |
|---|---|
| Protocol | AXI4-Lite |
| Address width | 32 bits |
| Data width | 32 bits |
| Register count | 16 |
| Clock | Single clock |
| Reset | Active-low asynchronous |

## 3. AXI Channels

- AW: Write Address
- W: Write Data
- B: Write Response
- AR: Read Address
- R: Read Data

All channels use VALID/READY handshaking.

## 4. Register Map

| Register | Address | Access | Reset |
|---|---|---|---|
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

## 5. Functional Requirements

1. Support independent read and write channels.
2. Accept write address and write data independently.
3. Support byte-level writes using WSTRB.
4. Generate write responses after accepting both
   write address and write data.
5. Generate read responses for accepted read addresses.
6. Support one outstanding read and one outstanding write.
7. Support simultaneous read and write operations.
8. Maintain stable response payloads during backpressure.
9. Reset all registers to zero.
10. Return SLVERR for invalid or unaligned accesses.

## 6. Byte Strobe Behavior

Each WSTRB bit controls one byte.

For a 32-bit data bus:

- WSTRB[0] controls bits [7:0].
- WSTRB[1] controls bits [15:8].
- WSTRB[2] controls bits [23:16].
- WSTRB[3] controls bits [31:24].

A zero WSTRB performs no register modification.

## 7. Reset Behavior

ARESETn is active-low.

When reset is asserted:
- All registers are cleared.
- Internal transaction state is cleared.
- Response VALID signals are deasserted.

## 8. Error Behavior

Invalid addresses and unaligned accesses return SLVERR.

Invalid writes must not modify any register.

## 9. Verification Requirements

- Directed testing.
- Randomized testing.
- Backpressure testing.
- Reset testing.
- Assertions.
- Functional coverage.
- Scoreboard checking.
- Regression automation.

## 10. Implementation Principles

- Synthesizable SystemVerilog.
- Modular architecture.
- Parameterized interfaces where practical.
- Consistent naming conventions.
- Clear documentation.
- Reusable RTL and verification components.
