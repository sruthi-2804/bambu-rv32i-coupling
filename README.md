# Coupling a Bambu-generated accelerator to an RV32I core

This repository records a study of what it actually costs to attach a
High-Level-Synthesis accelerator to a small in-order processor. The accelerator is
an 8-element integer dot product written in C and compiled to RTL by
[Bambu](https://panda.dei.polimi.it/?page_id=31) (PandA 2024.10). The processor is
my own five-stage RV32I core. They are joined by a custom instruction, `DOTACC`,
and the CPU blocks for the whole duration of the accelerator call.

The interesting part is not the dot product — it is the handoff: how the operands
get to the accelerator, who stalls and for how long, and whether the thing still
behaves the same after synthesis. Every number below came out of a simulation or a
Yosys run in this repository. Nothing is estimated.

This README describes **V1**, which deliberately takes the simplest option at every
decision point so the cost of the coupling itself is visible.

**V2 is complete.** It implements the interface in the research proposal — argument
block in memory, runtime element count, shared dual-port memory, blocking in EX —
and carries it through Sky130HD place-and-route. It lives on the
[`v2-shared-memory`](../../tree/v2-shared-memory) branch, summarised in
[V1 versus V2](#v1-versus-v2) below. V1 is preserved unchanged on `main` and in
`integration/cpu/` on both branches.

---

## Objective

Measure the cost of a tightly-coupled HLS accelerator on an in-order RV32I pipeline:

- Get a Bambu-generated block to run inside the CPU's own clock domain and reset.
- Reverse-engineer the generated memory interface well enough to feed it correctly.
- Pay the stall explicitly and measure it, rather than assuming a latency.
- Confirm the integrated design still matches itself after synthesis.

---

## Architecture

![CPU–accelerator architecture](docs/architecture.svg)

The CPU side is almost untouched: the decoder gains one output, and the pipeline
gains a hold/bubble term and a second register-file write port. Everything specific
to the accelerator lives in the controller, the scratchpad and the generated block.

### The `DOTACC` instruction

A single custom instruction in the RISC-V *custom-0* opcode space:

```
  31        25 24    20 19    15 14  12 11   7 6        0
 ┌────────────┬────────┬────────┬──────┬──────┬──────────┐
 │  0000000   │  rs2   │  rs1   │ 000  │  rd  │ 0001011  │
 └────────────┴────────┴────────┴──────┴──────┴──────────┘
       funct7                     funct3        custom-0
```

`DOTACC rd, rs1, rs2` — `rs1` holds the base byte address of vector `a`, `rs2` the
base byte address of vector `b`, and the 32-bit scalar result is written to `rd`.
The element count is not an operand; it is fixed at 8 inside the HLS kernel
(`DP_N` in `src/dot_product.h`).

The decoder change is small: `control_unit.sv` gains one output, `accel_instr`,
asserted on that encoding. The hazard unit also had to learn that `DOTACC` reads
both `rs1` and `rs2`, otherwise the load-use interlock would miss a dependency on
either base address.

### Blocking handshake

`accel_blocking_controller.sv` is a five-state machine sitting beside the decoder:

```
  IDLE ──custom_valid──> DRAIN ──!older_busy──> LAUNCH ──> WAIT ──accel_done──> COMMIT ──> IDLE
   │                       │                      │          │                   │
   └ hold+bubble           hold+bubble            hold       hold                commit_valid
     (detect cycle)        (wait for pipe         +start     +bubble             bubble, no hold
                            to empty)
```

- **DRAIN** waits until `ID/EX`, `EX/MEM` and `MEM/WB` are all invalid, so no older
  instruction is still in flight when the accelerator starts reading memory.
- **WAIT** holds the PC and `IF/ID` and injects bubbles until `done_port`.
- **COMMIT** writes the saved result to the saved `rd` through a second register-file
  write path, muxed ahead of the normal `MEM/WB` port, and releases the hold. The
  bubble stays asserted for that cycle so `DOTACC` never also executes as an
  ordinary instruction.

`custom_valid` is qualified with `!control_flush`, so a `DOTACC` sitting in `IF/ID`
behind a taken branch is squashed and never launches.

Blocking happens on the **decode side** in V1 — the PC and `IF/ID` freeze. Nothing
overlaps with the accelerator; the measured cost is therefore the full cost.

### Scratchpad, and why it exists

Bambu's generated block wants two independent read channels into memory in the same
cycle. The CPU's `data_memory` has one port. Widening it was measured before it was
rejected (`compatibility_tests/memory_interface/FINDINGS.txt`, generic Yosys `synth -nofsm`):

| Option | Cells |
|---|---|
| `data_memory` as-is | 18,748 |
| `data_memory` + 2 registered read ports | 35,130 (+87%) |
| dedicated 16×32 dual-read scratchpad | **1,576** |

So V1 uses a separate 16-word scratchpad (`integration/scratchpad/scratchpad.sv`)
mapped at byte addresses `0x40`–`0x7F`: one CPU write port, two accelerator read
ports. Stores in that window go to the scratchpad, stores outside it go to the
normal data memory.

### The generated memory interface

The accelerator's interface contract was established by sweeping it in isolation
against Icarus Verilog, independently of Bambu's own Verilator co-simulation. The
results are worth stating because most of them are not what I assumed:

- Read latency must be **exactly one registered cycle**. Combinational (latency 0)
  returns 224 instead of 240 — **silently**. No error, no hang, no X, just a wrong
  number. Latency 2 and 3 are also wrong.
- `M_DataRdy` is **ignored**. Forcing it low for an entire run still produces 240.
- Addresses are **byte** addresses with stride 4; `Mout_data_ram_size` is a size in
  **bits** (32), not bytes.
- `return_port` is **not held** — 240 at the `done` edge, 224 three cycles later. It
  must be captured on that edge, which is what the controller's `S_WAIT` does.
- Operands `a`/`b` need only be valid in the start cycle.
- Bambu's reset is **active-low**, so it is wired as `.reset(~reset)`.

That first point is the one worth remembering: the failure mode of getting the
memory contract wrong is a plausible-looking wrong answer, not a crash.

---

## Repository layout

```
src/                        HLS input: dot_product.c/.h (DP_N = 8), main.c reference
hls_out/                    Bambu output — dot_product.v (generated RTL), run scripts
integration/
  scratchpad/               16x32 dual-read scratchpad + unit testbenches
  cpu/                      V1 integration
    accel_blocking_controller.sv      the blocking FSM
    riscv/, riscv_cpu/                core RTL (2 files differ from baseline)
    tb_cpu_bambu.sv                   49-check integration testbench
    tb_cpu_bambu_step6.sv             89-check directed scenarios
    tb_cpu_bambu_timing.sv            cycle-level stall instrumentation
    tb_cpu_scratchpad.sv, tb_accel_*.sv, tb_control_unit_accel.sv
    run_step7_regressions.sh          regression driver
    run_dotacc_timing.sh              latency characterisation
    step7_results/                    logs, Yosys synthesis, schematics
    netlist_validation/               controller RTL-vs-netlist equivalence
      full_netlist_validation/        whole-design post-synthesis trace comparison
compatibility_tests/        feasibility phase: Verilator and Yosys compatibility,
                            memory-interface probing, area measurements
references/rv32i_core/      submodule: the unmodified baseline core, for diffing
                            and as the reference for the compatibility suites
```

The baseline core is a submodule pinned to the commit this work was built against,
rather than a copy, so the provenance is exact:

```sh
git clone --recurse-submodules https://github.com/sruthi-2804/bambu-rv32i-coupling.git
# or, in an existing clone:
git submodule update --init
```

Only `compatibility_tests/run_verilator_regression.sh` and the baseline-vs-integrated
diffs need it. The integration RTL and all five verification flows are self-contained.

Relative to the baseline core, the integration changes exactly two RTL files:
`control_unit.sv` (one decode output) and `riscv_cpu.sv` (controller instance,
scratchpad, accelerator instance, hold/bubble terms, second write port). Everything
else is untouched, which keeps the diff reviewable.

---

## Tools

Versions these results were produced with:

| Tool | Version | Used for |
|---|---|---|
| Bambu / PandA | 2024.10 | C → RTL for the dot-product kernel |
| Icarus Verilog | 12.0 | all integration and validation simulation |
| Yosys | 0.33 | synthesis, netlist generation, sequential equivalence |
| Verilator | 5.040 | baseline-core compatibility suites |
| Python | 3.12 | `prepare.py` in the netlist comparison flow |

Vivado is **not** installed and is not needed for anything in this repository.

The Bambu AppImage (~1.4 GB) is not committed. It is third-party GPL software;
download it from the [PandA project](https://panda.dei.polimi.it/?page_id=31) if
you want to regenerate `hls_out/dot_product.v`. The command used was:

```sh
bambu -I../src --top-fname=dot_product --clock-period=10 \
      --generate-tb=../src/main.c --tb-param-size=a:32,b:32 \
      --simulate --simulator=VERILATOR -v2 --no-clean ../src/dot_product.c
```

Co-simulation on Ubuntu 24.04 additionally needs `libtinfo5` and `gcc-multilib`,
and `--tb-param-size` is required for pointer arguments.

---

## Running the simulations

All scripts resolve paths relative to their own location, so they work from any
directory and from a clone anywhere.

```sh
# Integration regressions: scratchpad (38), integration (49), directed (89)
bash integration/cpu/run_step7_regressions.sh

# Blocking latency characterisation -> dotacc_timing.log / .csv
bash integration/cpu/run_dotacc_timing.sh

# Controller RTL vs synthesized netlist, sequential equivalence
bash integration/cpu/netlist_validation/run_check.sh

# Whole CPU+accelerator: synthesize, simulate the netlist, compare event traces
bash integration/cpu/netlist_validation/full_netlist_validation/run_compare.sh

# Baseline-core compatibility suites under Verilator
bash compatibility_tests/run_verilator_regression.sh
```

A single testbench by hand:

```sh
cd integration/cpu
iverilog -g2012 -s tb_cpu_bambu -o cpu_bambu_sim \
  tb_cpu_bambu.sv accel_blocking_controller.sv \
  riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv \
  riscv/riscv.srcs/sources_1/new/*.sv \
  ../scratchpad/scratchpad.sv ../../hls_out/dot_product.v
vvp cpu_bambu_sim
```

Each testbench prints per-check `PASS`/`FAIL` lines and ends in an `ALL PASS`
banner; the drivers grep for that banner rather than trusting the exit status.

---

## Verified results

### Integration regression — 176 checks, 0 errors

| Testbench | Checks | Covers |
|---|---|---|
| `tb_cpu_scratchpad` | 38 | scratchpad window decode, aligned stores, no leakage into data memory |
| `tb_cpu_bambu` | 49 | end-to-end `DOTACC`, operand staging, commit, port-conflict checks |
| `tb_cpu_bambu_step6` | 89 | four directed system scenarios (below) |

The 49-check run is the main one. Beyond the arithmetic (`x10 = 240`, dependent
`x13 = 245`, `memory[33] = 240`) it asserts the things that would make the coupling
unsafe rather than merely wrong: exactly 16 scratchpad writes and 2 normal-memory
writes, exactly one launch and one commit, eight paired accelerator read cycles, no
accelerator write requests, no cycle with a CPU write and an accelerator read at
once, no register write-port contention, and the PC held throughout.

`tb_cpu_bambu_step6`'s four scenarios: back-to-back `DOTACC` with a dependent
`ADDI`; a taken branch squashing a wrong-path `DOTACC`; `LW`-produced operands
feeding `DOTACC` through the load-use interlock; and reset asserted mid-operation
followed by a clean reboot, checking no stale launch or commit survives.

### Blocking cost — 15 CPU hold cycles

From `run_dotacc_timing.sh`, sampled on rising edges before non-blocking
assignments settle:

| | Cycles |
|---|---|
| IDLE (detect) | 1 |
| DRAIN (pipeline empty) | 3 |
| LAUNCH | 1 |
| WAIT | 10 |
| COMMIT (no hold) | 1 |
| **CPU hold total** | **15** |

Start-to-done inside the accelerator is 10 sampled cycles, and done-to-commit 1.
The whole 43-instruction test program runs in 61 cycles, so one `DOTACC` is about a
quarter of this program's runtime.

Two honest caveats. The DRAIN cost is a property of *this* program's pipeline
occupancy at the call site, not a constant. And the standalone Bambu block was
characterised at 9 cycles start-to-done under different edge conventions than the
10 sampled here — the two numbers are measured differently and should not be
subtracted to produce an "overhead". This is instrumentation, not calibration.

### Synthesis — Yosys, generic `synth -nofsm`

| Design | Cells |
|---|---|
| Baseline CPU (observed top) | 26,881 |
| Integrated CPU + accelerator + scratchpad | 57,350 |
| Scratchpad alone | 1,576 |

Both pass `check -assert`. The increase is dominated by the generated accelerator's
datapath, not by the coupling logic. These are generic-cell counts from an
open-source flow for comparison between the two designs — not vendor-mapped area,
and not an FPGA result.

### Controller sequential equivalence — proven

`run_check.sh` synthesizes `accel_blocking_controller.sv`, then runs Yosys
`equiv_simple -seq 5` and `equiv_induct -seq 20` against the RTL:

```
Found 44 $equiv cells in equiv:
  Of those cells 44 are proven and 0 are unproven.
  Equivalence successfully proven!
```

This covers the controller module only.

### Whole-design post-synthesis comparison — exact trace match

`run_compare.sh` is the strongest check here, and it is a simulation check, not a
proof. It:

1. regenerates the program image from the original verified testbench,
2. runs the instrumented RTL and records every architectural event,
3. synthesizes the whole `riscv_cpu` hierarchy — core, controller, scratchpad and
   generated accelerator — to a gate netlist with Yosys,
4. simulates that netlist against the same testbench with Yosys `simcells.v`,
5. `diff`s the two event traces.

Both sides report identical summaries and the diff is empty:

```
cycles=62 spad=16 dmem=2 launch=1 commit=1 reads=8 hold=15
x10=1 x13=1 lw77=1 store240=1 errors=0
FULL DESIGN CHECK PASS
FULL CPU+BAMBU RTL/NETLIST TRACE COMPARISON PASS
```

The trace records every write-back, scratchpad write, store, accelerator start and
commit with its cycle number, so the match is cycle-exact on this program — but it
is evidence from one stimulus, not equivalence over all inputs.

### Baseline core under Verilator — 11/11 suites

`compatibility_tests/logs/suite_results.txt` — the unmodified baseline core and its
directed suites run under Verilator, which the core's own repository had listed as
unsupported. This was the feasibility step that made the rest of the work possible
without a Vivado licence.

---

## V1 versus V2

V1 is the simplest thing that works, chosen so the handoff cost is measurable. V2
implements the interface in the research proposal and takes it through to silicon
layout.

| | **V1 (`main`)** | **V2 (`v2-shared-memory`)** |
|---|---|---|
| Operand passing | two base addresses in `rs1`/`rs2` | argument block in memory, pointer in `rs1` |
| Element count | fixed at 8, compiled into the kernel | runtime, passed in `rs2` |
| Memory | separate 16-word scratchpad at `0x40`–`0x7F` | shared dual-port data memory, no scratchpad |
| Blocking point | decode side — PC and `IF/ID` freeze | EX stage |
| Accelerator `M_DataRdy` | tied to a constant | driven by the adapter from a real access |
| Physical implementation | none, generic Yosys cell counts only | Sky130HD place-and-route, 7 configurations routed |
| Status | **verified**, results above | **complete**, see below |

### What V2 adds

Eight Bambu configurations of the same dot-product kernel, of which six are distinct
designs; seven taken through OpenROAD on Sky130HD. All seven reach timing closure
with zero routing DRC violations. Integrated `DOTACC` latency, computed from
post-route clock periods rather than requested ones, spans **4.03× at n=8 and 4.40×
at n=16**.

The designs retain antenna violations and implement memory in flip-flops rather than
an SRAM macro, so V2 is a **feasibility demonstration, not a tapeout-ready result**.
The autonomous architecture-exploration framework in the research proposal is **not
implemented**; V2 establishes the substrate it would operate on.

| V2 deliverable | path on `v2-shared-memory` |
|---|---|
| technical report | [`physical/REPORT.pdf`](../../blob/v2-shared-memory/physical/REPORT.pdf), [`REPORT.md`](../../blob/v2-shared-memory/physical/REPORT.md) |
| measurement dataset | [`physical/results.csv`](../../blob/v2-shared-memory/physical/results.csv) |
| findings and limitations | [`physical/FINDINGS.md`](../../blob/v2-shared-memory/physical/FINDINGS.md) |
| V2 CPU RTL | `integration/v2_ex/rtl/` |
| shared memory and adapter | `feasibility/shared_memory/` |
| generated accelerators | `feasibility/stage_d/c*/dot_product.v` |
| OpenROAD configuration | `physical/orfs/` |

Verification entry points, all runnable from a clone:

```sh
feasibility/shared_memory/run_tests.sh      # shared memory and adapter, 8 checks
feasibility/stage_d/verify_variants.sh      # each accelerator, 10 checks
integration/cpu/run_step7_regressions.sh    # V1 preserved, 3 testbenches, 87 checks
integration/v2_ex/run_tests.sh              # V2 CPU integration, 9 suites
integration/v2_ex/run_stage_c.sh --random   # full RV32I regression, 15 suites
integration/v2_ex/run_stage_d.sh            # CPU-integrated cycle measurement
physical/collect_results.sh                 # regenerate results.csv
```

`integration/decoupled/` and `integration/proposal_blocking/` were created as
starting points and remain byte-identical copies of `integration/cpu/`, so they are
not tracked. The V2 work lives in `integration/v2_ex/` instead.

---

## Limitations

Scope boundaries and known gaps, not a to-do list:

- **CPU loads from the scratchpad window return zero.** Reads in `0x40`–`0x7F` are
  not implemented; only the accelerator reads it. Stores must be word-aligned `SW`.
- **Fixed 8 elements.** Changing the vector length means re-running Bambu.
- **One operation at a time.** A single accelerator instance, one outstanding call,
  no overlap of any kind with CPU execution — that is the point of V1, but it means
  the measured 15 cycles is a worst case by construction.
- **The 15-cycle figure is program-dependent.** Its DRAIN component depends on what
  was in flight at the call site.
- **Formal equivalence covers the controller only.** The whole-design check is a
  cycle-exact trace comparison under one stimulus. No formal equivalence of the
  integrated CPU is claimed.
- **No physical implementation in V1.** No place-and-route, no Fmax, no timing
  closure, no post-route numbers, no board-level top or pin assignment. Cell counts
  are generic Yosys only, and the clock period given to Bambu (10 ns) is an HLS
  scheduling constraint rather than a validated frequency. V2 closes this gap on
  Sky130HD; see [V1 versus V2](#v1-versus-v2).
- **Timing instrumentation samples on rising edges** before non-blocking assignments
  settle, so all cycle counts follow that convention. Comparing them to numbers
  measured under a different convention is not meaningful.
- **No exception, interrupt or privilege interaction** beyond the reset-abort case.
  The baseline core implements an RV32I integer subset with no CSRs or traps.
- **`compatibility_tests/` is feasibility-phase work.** Its raw multi-MB Yosys
  transcripts are not committed; the distilled `stat_*.txt`, `SUMMARY.txt`,
  `latches*.txt` and `FINDINGS.txt` results that were actually used are.

---

## Third-party content

`hls_out/dot_product.v`, and on the `v2-shared-memory` branch the eight generated
accelerators under `feasibility/stage_d/c*/dot_product.v` and the earlier ones under
`feasibility/bambu_*/`, are produced by Bambu and include components from the
BAMBU/PANDA IP library tagged `PANDA_LGPLv3` and licensed under the GNU LGPL v3.
Those headers are preserved in the files as generated. See
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

The Bambu tool itself is not redistributed here.
