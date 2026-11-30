# APB-UART public tests

The Makefile builds the seven RTL modules for `apb_uart`. The tests drive its APB and UART pins directly, with a 25 MHz clock and 1 ps simulator precision.

## Run

From this directory, use the prepared cocotb 2.1.0 environment and system Icarus 11.

```bash
export VIRTUAL_ENV=/tmp/claude-1007/-home-xthanh-k68-Workspace-i2c-apb-uart/9968020a-bf4d-4aef-baa1-2d542876b168/scratchpad/venv
export PATH="$VIRTUAL_ENV/bin:/usr/bin:/bin"
unset PYTHONHOME
make RANDOM_SEED=1
python -m cocotb_tools.check_results results.xml
./run_seeds.sh
```

The script runs seeds 1, 7, 2026, 12345 and 424242 in separate simulator processes. Each writes its build, log and XML under `results/<seed>/`. The combined `results/summary.csv` records one row per test and seed, with simulated duration in ns. A failed test, missing test or simulator error makes the script exit nonzero. To replay one case, run e.g. `make RANDOM_SEED=7 COCOTB_TEST_FILTER=test_p4_1`.

## Test mapping

| Instructor ID | cocotb test | Check |
|---|---|---|
| P1.1 | test_p1_1 | Pins during reset and after release |
| P1.2 | test_p1_2 | Seven register reset values |
| P1.3 | test_p1_3 | Byte lanes, RFU bits and zero strobes |
| P2.1 | test_p2_1 | E1 on invalid and unaligned addresses |
| P2.2 | test_p2_2 | E3 during one 2400-baud TX frame |
| P2.3 | test_p2_3 | E5 after merging BAUD byte lanes |
| P3.1 | test_p3_1 | Six 8N1/8E1 frames and measured bit widths |
| P3.2 | test_p3_2 | TX completion relative to final stop bit |
| P3.3 | test_p3_3 | CTS during a frame and before start |
| P3.4 | test_p3_4 | Mid-frame soft reset and TX recovery |
| P4.1 | test_p4_1 | Eight RX frames with random formats and data |
| P4.2 | test_p4_2 | Reject 0.30-bit and 0.39-bit glitches |
| P4.3 | test_p4_3 | Injected and valid even/odd parity |
| P4.4 | test_p4_4 | First and second stop-bit errors and recovery |
| P4.5 | test_p4_5 | RX flags clear on the adjacent read |
| P5.1 | test_p5_1 | Overrun retains first byte and subsequent reception works |
| P5.2 | test_p5_2 | RTS after reset, RX completion and RXDATA read |
| P6.1 | test_p6_1 | TX-done interrupt across a 9600-baud frame |
| P6.2 | test_p6_2 | Soft reset restores registers, outputs and TX |
| P7.1 | test_p7_1 | Concurrent 100-byte TX and 100-byte RX streams |

## Port differences

- Python assertions implement all nine port properties at rising edges. Each cocotb test stops at its first failure. SV counts errors through the end of a test.
- The APB driver samples at the access-completion edge and drives the next phase 1 ps after the edge. Consecutive STAT reads complete two clocks apart. The RX scoreboard compares the single outstanding expected frame directly.
- Python's `random` uses cocotb's per-test seeding. The run log records the base seed. The SV and Python generators produce different vectors for a given seed.
- Functional coverage and unused APB stimulus modes (random idles, extended setup and extra access cycles) are omitted. The public frame counts, baud rates, error injections and bit-width tolerance follow the SV test bodies.
