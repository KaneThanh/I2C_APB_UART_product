# Implementation flow: synthesis to sign-off

This folder takes `rtl/` to a signed-off Tiny Tapeout layout. Every step follows the rules in
[docs/sta/STA_toi_uu_DC_ICC.md](../docs/sta/STA_toi_uu_DC_ICC.md); section 6 below maps each rule to the file that applies it.

## 1. Setup (once)

You need the LibreLane 3.0.14 nix-shell. It provides `yosys`, `sta` (OpenSTA), `eqy`, `verilator` and `librelane`. You also need the sky130A PDK.

```bash
nix-shell ~/librelane/shell.nix
```

```bash
export PDK_ROOT=$HOME/.ciel
```

Harden needs a separate checkout of your Tiny Tapeout repository. It holds `info.yaml`, `src/`, and `tt/` (tt-support-tools):

```bash
git clone -b ttsky26e https://github.com/TinyTapeout/tt-support-tools <TT_REPO>/tt
```

All commands below run in `flow_sta_layout/`. `TOP` defaults to `tt_um_hust_apb_uart`. Add `TOP=apb_uart` for the plain APB top: it is checked with STA, LEC and GLS but is not taped out.

## 2. Run order

Run the steps in this order. Each step must be clean before the next (rule: never carry violations forward).

| # | Command | Pass when | Read first |
|---|---|---|---|
| 1 | `make lint` | `LINT PASS: 0 %Warning` | `out/lint/*.log` |
| 2 | `make synth` | no error; 0 latches | `out/<TOP>/synth/stat.rpt`, `latch.rpt` |
| 3 | `make sta_all` | `setup_ws ≥ 0` at ss, no `NOT READY` line | `out/<TOP>/sta/pre_ss/summary.txt` |
| 4 | `make sta_ref` | `setup_ws ≥ 0` | `out/<TOP>/sta/ref_ss/summary.txt` |
| 5 | `make lec_syn` | `LEC PASS` | `out/<TOP>/lec/syn/eqy.log` |
| 6 | `make harden TT_REPO=<dir>` | LibreLane finishes, no timing checker error | `<TT_REPO>/runs/wokwi/final/metrics.json` |
| 7 | `make sta_post TT_REPO=<dir>` | `setup_ws ≥ 0` at ss/max, `hold_ws ≥ 0` at ff/min, 0 design-rule violators | `out/<TOP>/sta/post_*/summary.txt` |
| 8 | `make lec_pnr TT_REPO=<dir>` | `LEC PASS` | `out/<TOP>/lec/pnr/eqy.log` |
| 9 | `make gls ...` | all tests `PASS`, SDF annotated | `build/gls/<corner>/sim.log` |
| 10 | `make metrics TT_REPO=<dir>` | `Mọi tiêu chí bắt buộc: PASS` | `out/<TOP>/metrics.md` |

Steps 1–5 together: `make all`. Steps 7, 8 and 10 together: `make signoff TT_REPO=<dir>`.

### Step notes

- **Step 2.** The script stops on a missing module, a latch, an undriven net, or an unmapped cell. It prints `WARNING: n assign statements` if the netlist has any. This netlist is for STA, LEC and early GLS only, because LibreLane synthesises again.
- **Step 3.** Before layout the clock is ideal and wires have no RC. Setup that fails here means the RTL or the SDC is wrong; do not go to layout. Design-rule violations here are expected (reset and clock nets are not yet buffered) and are fixed by the resizer in layout.
- **Step 4.** The committee runs a common LibreLane configuration with LibreLane's default SDC, not ours. `sta_ref` checks the same netlist with that default SDC (`constraints/ref/`).
- **Step 6.** `harden` first runs `tt_export`: it copies `rtl/*.v`, `constraints/tt_um_hust_apb_uart.sdc` and `librelane_tt/config.json` into `<TT_REPO>/src/`. Check that `info.yaml` lists the same source files. To harden on GitHub instead, run `make tt_export TT_REPO=<dir>`, commit `src/`, push, and download the `gds` artifact into `<TT_REPO>/runs/wokwi`.
- **Step 7.** This is a cross-check of LibreLane's own 9-corner STA, with full path reports. Read `skew.rpt` for local skew and `recrem.rpt` for the reset.
- **Step 9.** The testbench comes from verification:

```bash
make gls GLS_CORNER=ss TB_TOP=tb_top TB_DUT=/tb_top/dut TB_FILES="..." TT_REPO=<dir>
```

- **apb_uart layout** (for GLS only): `make harden_apb`, then add `TOP=apb_uart` to steps 7–10. `RUN` defaults to the newest `librelane_apb_uart/runs/*`.

## 3. Reading the STA summary

One line per corner, for example:

```
pre ss setup_ws=21.840 setup_tns=0.000 hold_ws=0.112 hold_tns=0.000 max_slew=0 max_cap=0 max_fanout=0 async_hold_paths=0
```

| Field | Meaning | Must be |
|---|---|---|
| `setup_ws`, `hold_ws` | worst slack (ns), all path groups | ≥ 0 (hold: after layout) |
| `*_tns` | total negative slack | 0 |
| `max_slew/cap/fanout` | design-rule violators | 0 after layout |
| `async_hold_paths` | hold paths still timed from `rx`, `cts_n`, SPI pins | 0: proves the false path took effect; −1: read `exceptions.rpt` |

Then open the reports in this order: `check_setup.rpt` (must list no unconstrained endpoint), `violators.rpt`, then `setup.rpt` / `hold.rpt` for the worst paths of each group.

Path groups: `reg2reg` is the real design. `in2reg`, `reg2out` and `in2out` use **assumed** I/O budgets of 20 % of the period. A violation in an I/O group is less urgent than one in `reg2reg`. First check whether the budget is realistic.

## 4. Files

| File | Role |
|---|---|
| `Makefile` | all targets; `make help` |
| `synth/synth.tcl` | Yosys: link, latch and driver checks, map, tie cells, netlist |
| `constraints/tt_um_hust_apb_uart.sdc`, `constraints/apb_uart.sdc` | our SDC, used by OpenSTA and by LibreLane (PnR and sign-off) |
| `constraints/ref/librelane_base_*.sdc` | LibreLane default SDC, reference only (`sta_ref`) |
| `sta/sta.tcl` | OpenSTA, one corner, before or after layout |
| `librelane_tt/config.json` | Tiny Tapeout `src/config.json` |
| `librelane_apb_uart/config.json` | LibreLane config for `apb_uart` alone |
| `lec/run_eqy.sh` | eqy equivalence check |
| `gls/run_gls.sh` | Questa/ModelSim GLS with SDF |
| `signoff/collect_metrics.py` | sign-off table from `metrics.json` |
| `signoff/signoff_checklist.md` | G2–G9 checklist with evidence paths |

Outputs go to `out/<TOP>/` (`make clean` removes `out/`).

## 5. Constraint model

One SDC per top serves every stage. It reads `OPENLANE_SDC_IDEAL_CLOCKS`, the variable LibreLane's `base.sdc` uses. LibreLane sets it to 1 in `STAPrePNR` and to 0 in `STAPostPNR`; our Makefile sets it the same way.

| Item | Before CTS (`=1`) | After CTS (otherwise) |
|---|---|---|
| Clock | ideal, network latency 0.50 ns, transition 0.15 ns | propagated |
| Setup uncertainty | 0.55 = skew 0.30 + jitter 0.10 + margin 0.15 | 0.25 = jitter + margin |
| Hold uncertainty | 0.15 | 0.05 |
| I/O delay | 8 ns = 20 % of 40 ns, min 0 | same |
| Environment | driver `inv_2`, load 33.4 fF, derate ±5 %, max transition 0.75 ns, max cap 0.2 pF, max fanout 10 | same |
| Exceptions | hold false path from `rx`, `cts_n`, `spi_cs_n`, `spi_sclk`, `spi_mosi` (all enter 2-FF synchronisers) | same |

Jitter, margin, skew estimate, latency estimate and the I/O budget are **assumptions**. They are marked `[ASSUMED]` in the SDC; replace them when you have measured values. The post-CTS setup uncertainty equals LibreLane's default (0.25 ns), so results compare with the committee run.

`rst_n` is not given a false path: recovery and removal of the asynchronous reset stay checked.

## 6. Rules from the STA guide and where they are applied

| Rule (guide section) | Applied in |
|---|---|
| Link explicitly and stop on errors (6.1) | `synth.tcl`: `hierarchy -check`, `check -assert`; `sta.tcl` stops on a missing variable |
| Constraint checks before reading timing (6.1) | `sta.tcl`: `check_setup -verbose`, `report_clock_properties` |
| Split setup and hold uncertainty (3.1) | both SDC files |
| Pre-CTS: skew in uncertainty, ideal latency and transition; post-CTS: propagated clock, jitter + margin only (3.1) | `OPENLANE_SDC_IDEAL_CLOCKS` branch in both SDC files |
| Clock port excluded from I/O delays; budgets marked as assumptions (3.4, 3.5) | both SDC files |
| Driving cell and load on every port; library design rules not tightened (4, 7.1) | both SDC files |
| Asynchronous inputs: designer provides synchronisers; constraints only remove meaningless checks (5.2) | `sync_2ff` in RTL; `set_false_path -hold` in SDC |
| Exceptions give no warning when invalid: verify them (5.4) | `sta.tcl`: `exceptions.rpt`, `async_hold_paths` |
| Separate path groups so estimated I/O paths never hide reg→reg; critical range 10 %, weight 5 (7.4 g) | `group_path` in both SDC files |
| Read violators first, then path detail (6.2) | `sta.tcl` report order |
| Zero-interconnect sanity check before layout (6.5) | `sta.tcl`: `NOT READY FOR LAYOUT` note |
| Timing-driven options only for timing-critical designs (7.4 d) | `synth.tcl` plain `abc`; `SYNTH_STRATEGY "AREA 0"` |
| No high-fanout buffering in synthesis; buffer in layout (7.4 i) | pre-layout design-rule note in `sta.tcl`; LibreLane resizer |
| No `assign` in the handoff netlist (9) | `hilomap` without `-singleton`; `assign` warning in `make synth` |
| Equivalence check after synthesis and after layout (10) | `lec_syn`, `lec_pnr` |
| Setup at slow corner, hold at fast corner (PD 0, 12.1) | `sta_post`: ss + max RC, ff + min RC |
| Local skew, not only global skew (10.4) | `sta.tcl`: `skew.rpt` |
| Hold fixed after CTS with a margin (10.4) | `PL_RESIZER_HOLD_SLACK_MARGIN`, `GRT_RESIZER_HOLD_SLACK_MARGIN` |
| Each stage clean before the next (PD 0) | `SETUP_VIOLATION_CORNERS` and `HOLD_VIOLATION_CORNERS` = `["*"]`; design-rule violators are required items in `collect_metrics.py` |

## 7. Known risks

- **Not run yet.** These scripts were rewritten on 28/11/2026 on a machine without Yosys, OpenSTA or LibreLane. The first run may hit option-name differences in your tool versions. The most likely candidates are `group_path -critical_range/-weight`, `find_timing_paths`, `report_clock_skew` and the LibreLane keys `SETUP_VIOLATION_CORNERS` / `HOLD_VIOLATION_CORNERS`.
- **Design-rule violations at ss.** The 16/11 layout had 283 max-slew violations at ss. `make metrics` now fails on them. If they remain, look at which nets violate in `violators.rpt` of `sta_post`. Then try a lower `PL_TARGET_DENSITY_PCT`, or a non-zero `DESIGN_REPAIR_MAX_WIRE_LENGTH`.
- **Reset is not synchronised.** `rst_n` goes straight to every flip-flop's asynchronous reset. Recovery/removal are checked against the assumed 8 ns budget only; a real release close to a clock edge is not covered by STA.
- **Committee configuration.** The committee may not use our `config.json` or SDC. Step 4 (`sta_ref`) and LibreLane's default-SDC numbers are what they will see.
