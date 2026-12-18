# RV32I–Bambu Accelerator Coupling: A Feasibility Study

**Sky130HD physical implementation of a blocking custom instruction driving an HLS-generated accelerator over shared memory**

Prepared for review by Prof. Christian Pilato.
Author: Sruthi A. · Date: 18 December 2026

---

## Abstract

A five-stage RV32I core was extended with a blocking custom instruction,
`DOTACC`, that drives a Bambu-generated dot-product accelerator sharing the
CPU's data memory through a second port. Eight HLS configurations of the same
kernel were generated, of which six proved to be distinct designs; seven were
taken through Sky130HD place-and-route. All seven achieved timing closure with
zero routing DRC violations. Integrated instruction latency, derived from
post-route clock periods rather than requested ones, spans **4.03x at n=8 and
4.40x at n=16** across six distinct configurations, satisfying the >=2x
objective. The designs retain 56 to 154 antenna-violating nets and implement
memory in flip-flops rather than an SRAM macro, so this is a feasibility
demonstration and not a tapeout-ready result. The proposed autonomous
architecture-exploration framework is not implemented.

## Executive summary

**What was achieved.** A working CPU-accelerator coupling over shared memory,
verified under all tested hazard conditions, implemented in a real technology,
and measured end to end in nanoseconds.

**How the latency spread was obtained, stated plainly.** The >=2x objective was
met by generating configurations that are **substantially slower**, not by
making any configuration faster than the baseline. `c1_base` is the fastest
configuration for the n=8 and n=16 workloads, at 273.42 ns and 467.46 ns, and
already sits close to the single-channel bandwidth floor: **1.56x of the floor
at n=8 and 1.47x at n=16** (section 8.4). `c2_o0` is fastest at n=1, at
105.12 ns against c1_base's 123.48 ns, because at a single element the fixed
scheduling overhead dominates and the memory floor is irrelevant.
`c7_o0tight` reaches 1102.80 ns at n=8 by lengthening the HLS schedule. The spread is therefore evidence that **the design space is
measurable**, which is what a future exploration framework would need, and not
evidence of a performance improvement. Section 8.4 quantifies why no
configuration can move much in the fast direction.

**What limits the design.** The clock period is set by the CPU and the memory
interface, not by the accelerator, so HLS options cannot move frequency; they
can only move cycle counts. Area is dominated by the flip-flop data memory,
which is near-constant across configurations.

**What is not claimed.** Not tapeout readiness, not exhaustive architectural
correctness, and not any part of the autonomous exploration framework.

---

## Contents

1. Research Objective
2. System Architecture
3. Implementation Methodology
4. Experimental Configurations
5. Functional Verification
6. Physical Implementation Results
7. Latency Results
8. Critical-Path Analysis
9. Key Findings and Limitations
10. Conclusions and Future Work
11. Artifacts and Evidence Paths

---

This document reports a **feasibility demonstration**. It is not an
implementation of the proposed autonomous architecture-exploration framework,
and it does not claim tapeout readiness. Section 10 states explicitly what has
and has not been demonstrated.

Every number is taken from a log or report in this repository or in the
OpenROAD output tree. Paths are cited in section 11. All measurements are
reproducible with the commands in `FINDINGS.md` section 12.

---

## 1. Research Objective

### 1.1 The longer-term proposal

The research proposal is an **agent-guided architecture exploration framework**:
a system that would search the HLS configuration space automatically, use
models to decide which configurations are worth synthesising, and close the
loop with RTL-level verification so that each candidate is both measured and
proven correct before the next decision is made.

**None of that automation exists yet.** Every configuration in this study was
chosen by hand, every verification run was launched explicitly, and every
physical implementation was started manually.

### 1.2 What this study set out to demonstrate

Before an exploration framework is worth building, the thing it would explore
has to be shown to exist and to be measurable. This study establishes four
prerequisites:

1. **A real coupling.** An HLS-generated accelerator driven by a custom RISC-V
   instruction, sharing the CPU's data memory rather than a private scratchpad.
2. **Architectural correctness under the tested scenarios.** The custom
   instruction preserves register and memory semantics under forwarding,
   load-use hazards, branches and flushes, across the directed and random
   tests listed in section 5. This is simulation evidence over a finite test
   set, not an exhaustive proof.
3. **A measurable design space.** Different HLS configurations of the *same*
   kernel produce genuinely different hardware with measurably different
   latency.
4. **Physically grounded measurement.** Latency in nanoseconds from post-route
   timing, not cycle counts multiplied by a requested clock period.

The quantitative objective was a **≥2× spread in full CPU-integrated latency**
across at least four configurations of the same kernel. That objective has been
met, with the margins reported in section 7.

---

## 2. System Architecture

### 2.1 Overview

![Figure 1](figures/architecture.svg)

**Figure 1.** Integrated V2 design. The CPU owns port A of the shared memory;
the accelerator owns port B through the adapter. There is no private
scratchpad. DOTACC is detected in EX, where the controller holds the pipeline
for the whole accelerator run.

### 2.2 The DOTACC instruction

`DOTACC rd, rs1, rs2`, opcode `0001011`, funct3 `000`, funct7 `0000000`.

| field | meaning |
|---|---|
| `rs1` | pointer to an argument block in shared memory |
| `rs2` | element count |
| `rd` | destination for the scalar dot-product result |

Argument block layout:

```
[rs1 + 0]   base address of operand array A
[rs1 + 4]   base address of operand array B
[rs1 + 8]   result address — reserved, not read by this kernel
```

The reserved third word is defined but never read, so a future kernel producing
a vector result does not require a contract change. Verified by the
`reserved word never read` check in `tb_accel_ex_controller.sv`.

### 2.3 Blocking execution in EX

DOTACC blocks in the **EX stage**. The controller sequence is

```
IDLE  --custom_valid-->  DRAIN  --!ex_mem_valid-->  ARG0  -->  ARG1
                                                                 |
      IDLE  <--  COMMIT  <--accel_done--  WAIT  <--  LAUNCH  <---+
```

| state | action |
|---|---|
| `IDLE` | wait for `custom_valid`, latch `rd`, `rs1`, `rs2` |
| `DRAIN` | wait for `ex_mem_valid` to clear so older stores have committed |
| `ARG0` | read `[rs1]`, latch the A base address |
| `ARG1` | read `[rs1+4]`, latch the B base address |
| `LAUNCH` | assert `accel_start` for exactly one cycle |
| `WAIT` | hold the pipeline until `accel_done` |
| `COMMIT` | write the result to `rd`, release the hold |

Two control signals do distinct jobs, and both are load-bearing:

- **`cpu_hold`** freezes the PC, IF/ID and ID/EX, so DOTACC stays in EX.
- **`ex_bubble`** keeps DOTACC out of EX/MEM.

Bubbling ID/EX in the manner of the earlier ID-stage design would clear
`id_ex_valid`, and with it `custom_valid`, losing the instruction. Letting
DOTACC propagate into EX/MEM would hold `ex_mem_valid` high so the drain never
releases, deadlocking. Both failure modes were confirmed by deliberately
removing each control: the second produces zero launches.

The drain was **re-pointed, not removed**. The earlier ID-stage design waited
on all three downstream valid bits because its operands came from the register
file's combinational read ports with no forwarding. In EX the operands arrive
already forwarded, so that obligation moves to the forwarding network, and what
remains is memory ordering: an older store in EX/MEM commits on the edge out of
that stage, so `S_DRAIN` waits on `ex_mem_valid` alone.

### 2.4 Shared memory, and why port B is what it is

The CPU owns port A; the accelerator owns port B through the adapter. There is
**no private scratchpad**.

**Port A reads combinationally** because the MEM stage consumes load data in the
same cycle it drives the address.

**Port B reads registered with a fixed one-cycle latency** because the generated
accelerator is statically scheduled and *ignores its own `M_DataRdy` input*.
This was established by inspection and by measurement: `BMEMORY_CTRL` takes
`M_DataRdy` as an input and never references it in any expression, and an
injected-latency sweep shows the FSM never stalls. Any latency other than one
silently returns a wrong answer — 2 cycles yields 294 instead of 240 with no
error, no hang and no flag.

**This is the single most important architectural constraint in the design.**
It is why port B must never be arbitrated or stalled, why the adapter adds zero
cycles on both the address and read-data paths, and why the CPU must be held
for the entire accelerator run — a correctness requirement, not merely a
register-semantics one.

The array is deliberately **not reset-cleared**: clearing 8192 bits in one cycle
infers a flop array rather than a RAM. A simulation-only clear exists behind
`` `ifdef DMEM_SIM_CLEAR_ON_RESET `` for the random regression, which compares
against a reference model cleared per program; it is never defined for
synthesis.

---

## 3. Implementation Methodology

| stage | content | outcome |
|---|---|---|
| A | shared dual-port memory and Bambu adapter | 8 checks |
| B | EX-stage DOTACC integration | 9 suites, 39 checks each |
| C | full V2 regression against the RV32I suites | 15 suites |
| D | CPU-integrated cycle measurement | 8 configs × 3 counts |
| E | Sky130HD physical implementation | 7 configs routed |

**HLS generation.** Bambu/PandA 2024.10, `--channels-type=MEM_ACC_11`, kernel
`src/dot_product_n.c`, top function `dot_product`. The element count is a real
argument so `rs2` can carry it. Every configuration holds the channel type and
32-bit width constant; only internal scheduling options vary.

**Protocol facts established empirically**, not assumed: active-low reset,
access size encoded in **bits** not bytes, mutually exclusive `Mout_oe_ram` and
`Mout_we_ram`, no back-pressure input, and the base address `0x40000000` seen in
Bambu's testbench being an artifact of that testbench rather than of the
accelerator.

**Physical implementation.** OpenROAD-flow-scripts with Sky130HD, TT 25 °C
1.8 V, 10 ns constraint, `CORE_UTILIZATION=30`, 1-site cell padding on global
and detail placement, `SYNTH_MEMORY_MAX_BITS=16384`,
`SKIP_ANTENNA_REPAIR_POST_DRT=1`. All configurations are generated from a single
template so settings are identical by construction; this was verified by
hashing the `export` lines of every generated config.

Two settings required experiment. At the default `CORE_UTILIZATION=45` without
padding the design **did not route**: 67,974 violations falling only ~13 % per
iteration. Global route was completely clean and timing had over a nanosecond of
slack, which localised the problem to detailed-route pin access inside the dense
flip-flop memory. Dropping utilisation to 30 % and padding cells by one site
converged in 14 iterations.

---

## 4. Experimental Configurations

| config | HLS options | HLS cycles | distinct? |
|---|---|---|---|
| c1_base | `-O2 --clock-period=10` | 26 | yes |
| c2_o0 | `-O0 --clock-period=10` | 42 | yes |
| c3_nochain | `-O2 --clock-period=10 --no-chaining --do-not-chain-memories` | 44 | yes |
| c4_serial | `-O2 --clock-period=10 --serialize-memory-accesses` | 26 | **≡ c1_base** |
| c5_fastclk | `-O3 --clock-period=5 --speculative-sdc-scheduling` | 36 | yes |
| c6_o0slow | `-O0 --clock-period=10 --no-chaining --do-not-chain-memories --serialize-memory-accesses` | 67 | yes |
| c7_o0tight | `-O0 --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses` | 115 | yes |
| c8_ostight | `-Os --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses` | 115 | **≡ c7_o0tight** |

**Eight configurations, six distinct designs.**

### 4.1 c4_serial is equivalent to c1_base

`--serialize-memory-accesses` at `-O2` changed nothing. Identical CPU-integrated
cycle counts at every element count, and after place-and-route identical cell
area (590,748 µm²), minimum period (8.82 ns) and Fmax (113.40 MHz) to the digit.

The reason is architectural: with a single 32-bit channel the memory accesses
were **already serial**, so the option had nothing to serialise.

### 4.2 c8_ostight is behaviourally equivalent to c7_o0tight

This was checked rather than assumed, because different compiler flags do not
imply different hardware. The two generated files differ by **six lines, all
header comments** holding a timestamp, the AppImage mount path and the recorded
command line. With comments stripped:

```
3b03c4a11ac8e5a4cc43e7ea0352ad41   c7_o0tight/dot_product.v  (stripped)
3b03c4a11ac8e5a4cc43e7ea0352ad41   c8_ostight/dot_product.v  (stripped)
diff → no difference
```

`-O0` and `-Os` emit the **same netlist** for this kernel once the other options
are fixed. c6 differs from both, confirming the comparison method discriminates.
c8 was therefore not implemented; `results.csv` marks it `skipped_duplicate`
rather than `incomplete`, since a run would reproduce c7's numbers rather than
add evidence.

### 4.3 Why c6 and c7 succeeded where c1–c5 did not

c1–c5 varied options the single channel had already neutralised, which is why
c4 came out bit-identical to c1. c6 and c7 stack `-O0` with disabled chaining
**and** serialised accesses, where the scheduler finally has enough separate
operations for the options to **compose rather than overlap**. c7 adds a 2 ns
target, forcing remaining chains into more pipeline stages.

---

## 5. Functional Verification

### 5.1 Suites and counts

| suite | content | result |
|---|---|---|
| Stage A | memory, adapter, real accelerator over shared memory | **8/8 pass** |
| V1 preservation | 3 original testbenches, 87 checks | **3/3 pass** |
| Stage B | controller unit test + 8 variants × 39 checks | **9/9 pass** |
| Stage C | 2 module + 1 memory + 8 CPU + 4 random seeds | **15/15 pass** |
| verify_variants | per-accelerator, 10 checks each | **pass, all 8** |

Stage B covers: n=8 giving 240; n = 0, 1, 2, 3, 16; forwarding into both `rs1`
and `rs2` including from a load; stores to the argument block and to an operand
immediately before DOTACC; a dependent instruction immediately after; back-to-back
DOTACC; a taken branch over a DOTACC that must not launch; an untaken branch;
and exactly one launch and one writeback throughout.

### 5.2 Memory-latency verification

The critical property — that port B must deliver exactly one cycle of read
latency — is verified by sweeping injected latency and checking that the test is
**sensitive**, not merely permissive:

| injected latency | 1 | 2 | 3 | 4 | 8 |
|---|---|---|---|---|---|
| every configuration | **PASS** | FAIL | FAIL | FAIL | FAIL |

This matters especially for c7, whose `--clock-period=2` target could plausibly
have changed the external protocol. It did not.

### 5.3 Negative controls

An all-pass suite proves nothing without evidence that it can fail. Four
deliberate defects were injected. **Three were caught. The fourth was not, and
it is reported because it exposes a limitation of that particular test rather
than a property of the design:**

| injected defect | detected by |
|---|---|
| extra register in port B read path | result 294 instead of 240, exit 1 |
| `accel_start` asserted in `S_WAIT` as well as `S_LAUNCH` | 5 checks fail, 6 launches instead of 1 |
| DOTACC allowed into EX/MEM | deadlock, zero launches |
| FSM reset removed, registers powered up X | *not* detected — see below |

The fourth case is a **negative result about the test, not about the design**.
The accelerator
recovers from an all-X power-up with or without its FSM reset, because the FSM
walks back to idle long before the first DOTACC. The protective mechanism is
therefore not the reset, and the evidence that the walk is harmless is a
separate counter showing zero accelerator writes to shared memory before the
first launch.

### 5.4 A testbench defect found by the extension configurations

The Stage B testbench used fixed cycle budgets of 80–140, written when the
slowest variant took 87 cycles. c7 needs 224, so every check read `0`. Raising
the budget to a fixed 600 then broke the original five in the opposite
direction: the PC runs off the end of the 256-word instruction memory, wraps to
zero and executes the program again, appearing as 2–3 launches instead of 1.

The budget is now **completion-driven** — run until the expected writebacks
arrive, with a 2000-cycle timeout that still fails the checks if they never do.
This was a genuine defect in the test, not an accommodation of the new
configurations.

### 5.5 RTL identity

The RTL used for place-and-route was diffed file by file against the
repository: `riscv_cpu.sv`, `accel_ex_controller.sv`, `alu.sv`,
`control_unit.sv`, `register_file.sv`, `dual_port_data_memory.sv`,
`bambu_mem_adapter.sv` and the generated `dot_product.v` are **identical**.
There is no drift between what was verified and what was implemented.

---

## 6. Physical Implementation Results

Sky130HD, TT 25 °C 1.8 V, 10 ns constraint, identical settings throughout.
Minimum period is `10.0 − worst setup slack`, read from `6_finish.rpt`.

| config | cell area µm² | die µm² | min period | Fmax MHz | WNS | TNS | setup/hold | DRC | antenna net/pin | LEC |
|---|---|---|---|---|---|---|---|---|---|---|
| c1_base | 590,748 | 1,723,720 | 8.82 ns | 113.40 | 0.00 | 0.00 | 0 / 0 | **0** | 123 / 170 | pass |
| c2_o0 | 560,210 | 1,653,670 | 8.76 ns | 114.19 | 0.00 | 0.00 | 0 / 0 | **0** | 65 / 85 | pass |
| c3_nochain | 600,297 | 1,733,630 | 8.67 ns | 115.28 | 0.00 | 0.00 | 0 / 0 | **0** | 154 / 210 | pass |
| c4_serial | 590,748 | 1,723,720 | 8.82 ns | 113.40 | 0.00 | 0.00 | 0 / 0 | **0** | 123 / 170 | pass |
| c5_fastclk | 585,963 | 1,711,780 | 8.82 ns | 113.33 | 0.00 | 0.00 | 0 / 0 | **0** | 100 / 150 | pass |
| c6_o0slow | 561,356 | 1,655,820 | 8.79 ns | 113.71 | 0.00 | 0.00 | 0 / 0 | **0** | 56 / 85 | pass |
| c7_o0tight | 563,547 | 1,646,680 | 9.19 ns | 108.78 | 0.00 | 0.00 | 0 / 0 | **0** | 78 / 116 | pass |

**Timing closure achieved** for all seven: WNS 0.00 with positive worst slack,
TNS 0.00, zero setup and zero hold violations.

**Routing DRC clean** for all seven: `5_route_drc.rpt` is empty.

**Antenna signoff not achieved.** See section 9.3.

### 6.1 Area composition

Cell area is dominated by sequential logic, because the 256×32 data memory is
implemented in flip-flops. For c1_base:

| class | count | area µm² | share |
|---|---|---|---|
| sequential | 10,426 | 308,214 | **52 %** |
| multi-input combinational | 29,624 | 193,101 | 33 % |
| clock buffer | 1,652 | 35,084 | 6 % |
| tap | 22,701 | 28,403 | 5 % |
| timing repair buffer | 2,206 | 19,082 | 3 % |

Of the 10,426 flip-flops, 8,192 are the data memory array. **Absolute area
values in this report must be read with that in mind** — a design using an SRAM
macro would be substantially smaller, and the relative comparison between
configurations is far more meaningful than the absolute numbers.

---

## 7. Latency Results

### 7.1 CPU-integrated cycles

Measured inside the V2 CPU from the cycle DOTACC is first seen in EX to the
cycle its result is written to `rd`, inclusive. The CPU-side overhead is a
constant **6 cycles** in every run: 2 to reach the argument fetch, 2 for the two
argument words, 1 to launch, 1 to commit.

| config | n=1 | n=8 | n=16 |
|---|---|---|---|
| c1_base | 14 | 31 | 53 |
| c2_o0 | 12 | 47 | 87 |
| c3_nochain | 26 | 49 | 79 |
| c4_serial | 14 | 31 | 53 |
| c5_fastclk | 17 | 41 | 73 |
| c6_o0slow | 23 | 72 | 128 |
| c7_o0tight | 29 | 120 | 224 |

### 7.2 Physically derived latency

`latency = cycles × post-route minimum period`.

| config | n=1 | n=8 | n=16 |
|---|---|---|---|
| c1_base | 123.48 ns | 273.42 ns | 467.46 ns |
| c2_o0 | 105.12 ns | 411.72 ns | 762.12 ns |
| c3_nochain | 225.42 ns | 424.83 ns | 684.93 ns |
| c5_fastclk | 149.94 ns | 361.62 ns | 643.86 ns |
| c6_o0slow | 202.17 ns | 632.88 ns | 1125.12 ns |
| c7_o0tight | 266.51 ns | **1102.80 ns** | **2058.56 ns** |

### 7.3 Spread

| n | fastest | slowest | ratio | ≥2× |
|---|---|---|---|---|
| 1 | c2_o0, 105.12 ns | c7_o0tight, 266.51 ns | **2.535×** | met |
| 8 | c1_base, 273.42 ns | c7_o0tight, 1102.80 ns | **4.033×** | met |
| 16 | c1_base, 467.46 ns | c7_o0tight, 2058.56 ns | **4.404×** | met |

Arithmetic check: 1102.80 / 273.42 = 4.0333; 2058.56 / 467.46 = 4.4037.
120 × 9.19 = 1102.8; 224 × 9.19 = 2058.56; 31 × 8.82 = 273.42;
53 × 8.82 = 467.46.

**Six distinct configurations** against a requirement of four, and the spread
exceeds 2× at every element count including the meaningful n=8 and n=16.

**How the spread was obtained.** It comes from configurations that are slower,
not from any configuration that is faster. `c1_base` is the fastest
configuration at n=8 and n=16 and already sits at 1.56× of the single-channel
bandwidth floor at n=8 and 1.47× at n=16 (section 8.4), so there is very little
room to move in that direction. At n=1 the fastest is `c2_o0` at 105.12 ns,
where fixed scheduling overhead rather than memory bandwidth decides the
ordering. `c7_o0tight` is 4.03× slower at n=8 because its
HLS schedule is longer and because its post-route period is 9.19 ns against
c1_base's 8.82 ns. The result demonstrates that the configuration space is
**measurable and well separated**, which is the prerequisite an exploration
framework needs; it is not a demonstration of improved performance.

### 7.4 An interim negative result, recorded

With c1–c5 alone the spread was **1.55× at n=8 and 1.63× at n=16** — the
objective was *not* met, and that was reported as a negative result before the
extension configurations existed. It is retained here because the path from
that result to the final one is the substance of the finding: the first five
configurations varied options the architecture had already neutralised.

---

## 8. Critical-Path Analysis

### 8.1 Worst setup paths

| config | worst setup path | nature |
|---|---|---|
| c1_base | `Controller_i._present_state[18]` → `dmem_inst.accel_rdata[11]` | accelerator → memory |
| c3_nochain | `Controller_i._present_state[14]` → `dmem_inst.accel_rdata[25]` | accelerator → memory |
| c5_fastclk | `Controller_i._present_state[14]` → `dmem_inst.accel_rdata[17]` | accelerator → memory |
| c2_o0 | `ex_mem_valid` → `ex_mem_alu_result[30]` | CPU internal |
| c6_o0slow | `mem_wb_rd[3]` → `ex_mem_alu_result[28]` | CPU internal |
| c7_o0tight | `mem_wb_rd[3]` → `instruction[26]` | CPU writeback → fetch |

**No configuration is limited by logic inside the accelerator's datapath.**
Three are limited by the accelerator-to-memory handoff — the adapter and the
port B read register — and three by CPU paths. c7's is the writeback-to-fetch
loop through the forwarding network, branch resolution and the instruction
memory, which belongs entirely to the CPU.

### 8.2 Consequence: frequency is nearly a constant

Achieved periods span **8.67 to 9.19 ns**, a 6 % range, and five of the six fall
within 8.67–8.82 ns, a 1.7 % range. The structures that set the period — the
CPU pipeline, the adapter, the port B read register — do not change between
configurations, so **HLS options cannot reach them**. The residual variation is
a layout effect: as the accelerator's size and shape change, CPU logic is
displaced and its wire delays change with it.

The practical consequence is that **the nanosecond ratio tracks the cycle
ratio**, and the only lever the architecture leaves open for creating a latency
spread is separating cycle counts. That is precisely what c6 and c7 do.

### 8.3 Validation of the memory timing model

The critical path in three configurations terminates at
`dmem_inst.accel_rdata[*]`, the port B read register, closing with 1.18–1.33 ns
of margin. This is direct evidence that the **fixed one-cycle port B read
latency established in Stage A is physically realisable** at the achieved
frequencies, rather than an assumption carried untested into the physical flow.

### 8.4 The bandwidth floor

The kernel loads two words per multiply-accumulate — arithmetic intensity 0.5
MAC per word. With one 32-bit channel at one word per cycle, **2n cycles is a
floor no scheduling option can cross**. At n=16 the floor is 32 accelerator
cycles; measured values are 47, 73, 67, 81, 122 and 218, that is 1.47× to 6.81×
of the floor.

This explains the shape of the whole experiment. Configurations can be made
arbitrarily *slower* than the floor by lengthening the schedule, but none can
approach it more closely than c1_base already does. The spread is therefore
obtained by making configurations slower, not faster — a point worth being
explicit about, since it means the fastest configuration, not the slowest, is
the one near the architectural limit.

---

## 9. Key Findings and Limitations

### 9.1 Findings

**The coupling works and is correct under every scenario tested.** The claim is
bounded by the test set in section 5 and by the fact that synthesis itself is
not formally verified; it is not a proof of architectural correctness in
general. DOTACC executes in EX with correct register and memory semantics
under forwarding, load-use hazards,
stores immediately before the instruction, dependent instructions immediately
after, back-to-back issue, and branch flushes. 15 regression suites covering the
unmodified RV32I core pass against the V2 CPU with **identical aggregate CPI**
to the V1 baseline on all four random seeds, confirming the changes are
cycle-neutral on code containing no DOTACC.

**The design space is real but narrower than the option list suggests.** Eight
configurations produced six distinct designs. Two options that appeared
independent were not: `--serialize-memory-accesses` at `-O2` was a no-op, and
`-O0` versus `-Os` produced byte-identical netlists.

**Latency separation must come from cycles, not frequency.** Shown in section 8.

**Area is dominated by the memory, not the accelerator.** The flip-flop data
memory is a near-constant ~480,000 µm² at synthesis across configurations,
varying by under 6 µm². Accelerator differences appear in the remaining logic.

### 9.2 Performance/area trade-off

The trade-off is weak and runs in an unexpected direction. c7_o0tight is
**4.03× slower** than c1_base at n=8 but only **4.6 % smaller** in cell area
(563,547 vs 590,748 µm²). Lengthening the schedule does not buy meaningful area,
because the area is dominated by the memory and the CPU, neither of which the
HLS configuration touches.

### 9.3 Antenna violations — unresolved

| config | violating nets | violating pins |
|---|---|---|
| c1_base, c4_serial | 123 | 170 |
| c2_o0 | 65 | 85 |
| c3_nochain | 154 | 210 |
| c5_fastclk | 100 | 150 |
| c6_o0slow | 56 | 85 |
| c7_o0tight | 78 | 116 |

Every one is a **met1 side-area ratio violation**: the limit is 400 and measured
partial area ratios run 465–590, so they exceed the limit by 16–48 %. met1 is
the lowest routing metal and carries the dense local wiring of the 8,192-flop
memory, which is where they concentrate.

Diodes *were* inserted by the global-route antenna repair, which ran normally
and drove its own count from 283 to 0. What is skipped is the
**post-detailed-route** repair, because OpenROAD crashes in it:

```
drt::gcNet::~gcNet() → FlexGCWorker::Impl::~Impl() → FlexDRWorker::~FlexDRWorker()
→ drt::FlexDR::searchRepair()
```

The crash destroyed a routed database once and cost a full re-run, so the repair
is disabled by `SKIP_ANTENNA_REPAIR_POST_DRT=1`. The untested remedy is raising
`MIN_ROUTING_LAYER` from met1 to met2; it was not attempted because it changes
area and timing and would invalidate the comparison unless every configuration
were re-run.

### 9.4 No SRAM macro

`instance__count__macros` is 0 in all seven. None of the platform's
`sky130_sram_1rw1r_*` macros fits: **port A reads combinationally while every
macro is synchronous**, port B can write so two write ports are needed, and
there is no 32-bit-wide part. ORFS can generate macros through `AUTO_MEMORIES`
and `tools/FakeRAM2.0`, including an `AUTO_MEMORIES_REGFILES` path intended for
arrays that cannot be SRAM; **this was not tested** and is the most obvious next
step for reducing area.

### 9.5 Boundaries of this demonstration

- **Not tapeout-ready.** Timing-closed and DRC-clean, but not antenna-clean.
- **One kernel.** A dot product with arithmetic intensity 0.5, which is
  bandwidth-bound by construction.
- **One memory configuration.** A single 32-bit channel throughout, as the
  proposal specifies.
- **Logical equivalence is partial.** LEC passes on post-synthesis netlist
  versus final netlist, so place-and-route is proven to preserve logic.
  **Synthesis itself is trusted, not formally verified**; the RTL-level evidence
  is the simulation results in section 5.
- **No automation.** Every configuration, run and decision was manual.

---

## 10. Conclusions and Future Work

### 10.1 What has been demonstrated

1. An HLS-generated accelerator can be coupled to an RV32I pipeline through a
   custom blocking instruction sharing the CPU's data memory, with **no private
   scratchpad**, and architectural semantics are preserved **under every hazard
   condition tested**. The evidence is simulation over the directed and random
   suites of section 5; no exhaustive or formal correctness claim is made.
2. The coupling survives physical implementation: seven configurations routed on
   Sky130HD with **timing closure and zero routing DRC violations**.
3. Different HLS configurations of the same kernel produce measurably different
   hardware, with a **4.03× latency spread at n=8 and 4.40× at n=16**, derived
   from post-route timing rather than requested clock periods.
4. The dominant architectural constraints were identified and measured: the
   statically scheduled accelerator's fixed one-cycle memory latency, the
   single-channel bandwidth floor, and the fact that the clock period belongs to
   the CPU and memory rather than the accelerator.

### 10.2 What has **not** been demonstrated

The proposed research — **automated architecture exploration, model-guided
configuration decisions, and RTL-verified closure of the exploration loop** — is
not implemented. This study provides the substrate such a framework would
operate on, and evidence that the substrate behaves measurably, but the
framework itself does not exist.

Specifically absent: any automated search over the configuration space; any
model that predicts which configurations are worth synthesising; any automated
link between a verification outcome and the next exploration decision.

### 10.3 Future work

**Immediate, to complete physical signoff.**
Resolve the antenna violations, either by raising `MIN_ROUTING_LAYER` and
re-running all configurations, or by fixing the OpenROAD crash. Evaluate
`AUTO_MEMORIES_REGFILES` to replace the flip-flop memory with a generated macro,
which would substantially reduce area and probably ease routing.

**Toward the proposed framework.**
The three no-op or duplicate configurations found here are exactly what an
automated explorer must learn to avoid, and they were only detectable by
generating the RTL and comparing it. A useful first automation step is therefore
a **cheap equivalence filter** — compare generated netlists before committing to
a two-hour physical run. In this study such a comparison identified **25 %
redundancy among the eight HLS candidates**: `c4_serial` duplicates `c1_base`
and `c8_ostight` duplicates `c7_o0tight`.

The two were caught at different points, which is itself the argument for the
filter. `c8_ostight` was identified **before** place-and-route by comparing the
generated RTL, so no implementation time was spent on it. `c4_serial` was not,
and was routed in full before its duplication became evident — roughly two
hours of place-and-route that produced numbers identical to `c1_base` in every
digit. An automated filter applied at generation time would have caught both.

**Toward a stronger benchmark.**
The dot product is bandwidth-bound at intensity 0.5, so scheduling options can
only make it slower. A kernel with reusable operands, such as matrix-vector
multiplication, would let scheduling choices change the compute-to-load ratio
and produce spread in both directions. That is a change of benchmark, not of
architecture, and is deliberately left outside this study.

---

## 11. Artifacts and Evidence Paths

### 11.1 Repository state

| item | value |
|---|---|
| repository | `bambu-rv32i-coupling` |
| branch | `v2-shared-memory` |
| commit this document was generated from | `@@COMMIT@@` |

The commit is stamped at generation time by `make_pdf.py`, so it names the
state of the sources and the dataset that produced this PDF. Regenerating from
that commit reproduces this document.

### 11.2 Paths

| item | path |
|---|---|
| V1 reference, preserved untouched | `integration/cpu/` |
| V2 CPU RTL | `integration/v2_ex/rtl/` |
| EX-stage controller | `integration/v2_ex/rtl/accel_ex_controller.sv` |
| shared memory and adapter | `feasibility/shared_memory/` |
| generated accelerators | `feasibility/stage_d/c*/dot_product.v` |
| Bambu generation script | `feasibility/stage_d/generate_configs.sh` |
| accelerator verification | `feasibility/stage_d/verify_variants.sh` |
| Stage A regression | `feasibility/shared_memory/run_tests.sh` |
| Stage B regression | `integration/v2_ex/run_tests.sh` |
| Stage C regression | `integration/v2_ex/run_stage_c.sh` |
| Stage D measurement | `integration/v2_ex/run_stage_d.sh`, `stage_d_results.txt` |
| power-up check | `integration/v2_ex/run_powerup_check.sh` |
| ORFS config template and installer | `physical/orfs/` |
| results extractor | `physical/collect_results.sh` |
| machine-readable dataset | `physical/results.csv` |
| detailed findings | `physical/FINDINGS.md` |
| archived per-config reports | `physical/orfs/results_*/` |
| failed first route attempt, retained | `physical/orfs/run1_util45_unrouted/` |
| OpenROAD outputs | `~/OpenROAD-flow-scripts/flow/{logs,reports,results}/sky130hd/rv32i_dotacc_*/base/` |

Key source reports: `6_report.json` (area, Fmax, violation counts),
`6_finish.rpt` (WNS, TNS, worst slack, critical paths), `5_route_drc.rpt` (DRC,
empty when clean), `drt_antennas.log` (antenna nets and pins),
`6_final_lec.log` (logical equivalence).
