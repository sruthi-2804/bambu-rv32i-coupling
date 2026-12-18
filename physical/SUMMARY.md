# RV32I–Bambu Coupling: Feasibility Gate Results

**Sruthi A. · 18 December 2026**

Response to the feasibility gate set out on 1 December. Stages 3 and 4 of the
earlier plan are set aside. Every figure below is measured; supporting detail is
in the 16-page technical report accompanying this note.

Source revision: branch `v2-shared-memory`, commit `@@COMMIT@@` — regenerating from it reproduces this document and its dataset.

---

## 1. Feasibility gate

| requirement | status | evidence |
|---|---|---|
| Working implementation flow with real Fmax and area | **met** | OpenROAD on Sky130HD, TT 25 °C 1.8 V. Seven configurations taken through to GDS. All seven reach timing closure — WNS 0.00, TNS 0.00, zero setup and zero hold violations — with **zero routing DRC violations**. |
| Accelerator on the shared data-memory port, not a scratchpad | **met** | One `dual_port_data_memory`, 256 × 32 bits. CPU owns port A, accelerator owns port B through an adapter. The V1 16-word scratchpad is removed. |
| At least four Bambu variants of one kernel, in-situ latency spanning 2× | **met** | Eight configurations generated, **six distinct designs**. CPU-integrated latency spread **4.03× at n=8 and 4.40× at n=16**, computed from post-route clock periods. |

The kernel is unchanged throughout: a signed integer dot product with the
element count as a runtime argument. `DOTACC rd, rs1, rs2` passes a pointer to
an argument block in `rs1` and the element count in `rs2`, and blocks in the EX
stage for the whole accelerator run.

---

## 2. Results

Six distinct designs. Cycles are CPU-integrated, measured from the cycle `DOTACC`
is first seen in EX to the cycle its result is written to `rd`, inclusive.

| variant | HLS options (all with `--channels-type=MEM_ACC_11`) | cycles n=8 | cycles n=16 | area µm² | Fmax MHz |
|---|---|---|---|---|---|
| c1_base | `-O2 --clock-period=10` | 31 | 53 | 590,748 | 113.41 |
| c2_o0 | `-O0 --clock-period=10` | 47 | 87 | 560,210 | 114.20 |
| c3_nochain | `-O2 -cp=10 --no-chaining --do-not-chain-memories` | 49 | 79 | 600,297 | 115.29 |
| c5_fastclk | `-O3 --clock-period=5 --speculative-sdc-scheduling` | 41 | 73 | 585,963 | 113.34 |
| c6_o0slow | `-O0 -cp=10 --no-chaining --do-not-chain-memories --serialize-memory-accesses` | 72 | 128 | 561,356 | 113.71 |
| c7_o0tight | as c6 with `--clock-period=2` | 120 | 224 | 563,547 | 108.78 |

Two further configurations were generated and are excluded as non-independent:
**c4_serial** is identical to c1_base in cycles, area and Fmax, because
`--serialize-memory-accesses` at `-O2` has nothing to serialise on a single
channel; **c8_ostight** produces RTL byte-identical to c7_o0tight once comments
are stripped, so `-O0` and `-Os` emit the same netlist here.

Latency, cycles × post-route minimum period:

| | n=8 | n=16 |
|---|---|---|
| fastest | c1_base, **273.4 ns** | c1_base, **467.5 ns** |
| slowest | c7_o0tight, **1102.8 ns** | c7_o0tight, **2058.6 ns** |
| **spread** | **4.03×** | **4.40×** |

The spread is obtained by configurations that are slower, not faster. c1_base is
the fastest design at n=8 and n=16 and already sits at 1.56× and 1.47× of the
bandwidth floor derived in §3b, so there is little room to move in that
direction. At n=1 the ordering differs and c2_o0 is fastest, because fixed
scheduling overhead rather than bandwidth decides that case.

---

## 3. Technical explanations

### a. Why V1 DRAIN cost 3 cycles, and what changes in EX

`S_DRAIN` contains no counter. It waits on one signal, which the V1 pipeline
defines as the OR of the three valid bits downstream of ID:

```
older_busy = id_ex_valid || ex_mem_valid || mem_wb_valid
```

`cpu_hold` freezes the PC and IF/ID while `cpu_bubble` kills only the ID/EX
input, so older instructions keep shifting and one valid bit clears per cycle.
**Three is the pipeline depth behind ID, not a constant.** Measured against the
unmodified V1 controller, from a full pipeline:

```
 t  state   older_busy  id_ex ex_mem mem_wb
 0  DRAIN   1           0     1      1
 1  DRAIN   1           0     0      1
 2  DRAIN   0           0     0      0
 3  LAUNCH  0           0     0      0
```

In EX the drain is **1 cycle**, and structurally cannot be longer. Operands now
arrive already forwarded, so the register-correctness obligation moves to the
forwarding network and only memory ordering remains: the drain waits on
`ex_mem_valid` alone. Because the EX/MEM bubble is asserted in the detection
cycle, `ex_mem_valid` is already clear when the FSM reaches `DRAIN`. Traced on
the real V2 CPU at n=8:

| cycle | 5 | 6 | 7 | 8 | 9 | 10–34 | 35 |
|---|---|---|---|---|---|---|---|
| state | IDLE | DRAIN | ARG0 | ARG1 | LAUNCH | WAIT ×25 | COMMIT |
| `ex_mem_valid` | 1 | 0 | 0 | 0 | 0 | 0 | 0 |

Residency 1/1/1/1/1/25/1 sums to 31, the measured figure.

**The total CPU-side cost does not fall.** EX-stage blocking trades variable
drain for fixed argument fetch:

| | V1 | V2 |
|---|---|---|
| detection | 1 | 1 |
| pipeline drain | **1–3**, program-dependent | **1**, fixed |
| argument fetch | — (operands read from register ports) | **2** |
| launch, commit | 1 + 1 | 1 + 1 |
| **CPU-side total** | **4–6** | **6, constant** |

What improves is determinism: V1's cost depended on what was in flight at the
call site, V2's does not. No cycle saving is claimed.

### b. What limits the latency spread on a single shared port

The kernel loads two words per multiply-accumulate — arithmetic intensity 0.5
MAC per word. With one 32-bit channel delivering one word per cycle, **2n cycles
is a floor no scheduling option can cross**. At n=16 the floor is 32 accelerator
cycles; the measured values are 47, 67, 73, 81, 122 and 218, that is **1.47× to
6.81× of the floor**.

Configurations can therefore be made arbitrarily slower by lengthening the
schedule, but none approaches the floor more closely than c1_base already does.
The spread exists because the slow end is open, not because the fast end moved.

Two further effects compress the ratio. The clock period is nearly constant
across variants, 8.67 to 9.19 ns, because in every design the critical path lies
in the CPU, the adapter or the port B read register rather than inside the
accelerator datapath — so HLS options cannot reach the structures that set the
frequency. And the constant 6-cycle CPU-side overhead is added to both ends,
pulling every ratio toward 1: at n=8 the accelerator-only ratio is 4.56× while
the integrated ratio is 4.03×.

### c. How Fmax was obtained

1. Constrain at **10.0 ns**, identical SDC for every variant.
2. Run OpenROAD to completion and read the **worst setup slack** from
   `6_finish.rpt`, the final stage. No intermediate-stage timing is used.
3. **Minimum period = 10.0 ns − worst setup slack.**
4. **Fmax = 1 / minimum period**, cross-checked against OpenROAD's own
   `finish__timing__fmax__clock:core_clock` metric.

Both figures derive from the same post-route timing. Quoted to two decimals they
are not exact reciprocals of one another: c1_base is 8.8178 ns and 113.407 MHz
at full precision, printed as 8.82 ns and 113.41 MHz.

A negative WNS would have been reported as "routed, timing not met", not as
closure. None occurred: all seven designs show WNS 0.00 with positive worst
slack.

---

## 4. Limitations

**The memory-channel configuration was held fixed.** Every variant uses
`--channels-type=MEM_ACC_11` and nothing else; `--channels-number`,
`--memory-allocation-policy` and `--memory-ctrl-type` were not used. The spread
in §2 comes from scheduling options — optimisation level, chaining, memory-access
serialisation and clock target — **not from exploring Bambu's memory-channel
options**, and the two should not be conflated.

This follows from the second gate requirement. `dual_port_data_memory` gives the
accelerator exactly one port, so `MEM_ACC_11` is the only channel type the
architecture admits; `MEM_ACC_N1` and `MEM_ACC_NN` with more than one channel
would require additional accelerator-side memory ports and a multi-channel
adapter. Whether a second channel breaks the 2n floor is therefore an open
question, answerable only by changing the memory architecture.

**Antenna violations remain**, 56 to 154 violating nets and 85 to 210 violating
pins per design, every one a met1 side-area ratio violation concentrated in the
memory's local wiring. Diodes were inserted by the global-route repair; the
post-detailed-route repair is disabled because OpenROAD crashes in it. The
designs are timing-closed and DRC-clean but **not antenna-clean**, so no tapeout
readiness is claimed.

**Memory is flip-flops, not an SRAM macro.** Zero macros were inferred: port A
reads combinationally while every available `sky130_sram_1rw1r_*` macro is
synchronous, port B can write so two write ports are needed, and no 32-bit-wide
part exists. The 8,192-bit array accounts for 52% of non-fill cell area, so the
**absolute** areas above should be read with that in mind; the **relative**
comparison between variants is the meaningful figure.

---

## Note on verification scope

Verification exceeded the requested minimum in one respect, and the excess was
load-bearing. Characterising the generated memory interface showed that the
accelerator **takes `M_DataRdy` as an input and never references it**: it is
statically scheduled against a one-cycle memory. No Bambu option documents this.
Had the shared memory been built with arbitration or variable latency, the
accelerator would have returned **wrong answers silently** — an injected 2-cycle
latency yields 294 instead of the correct 240, with no stall, no hang and no
error flag.

That finding determined three decisions: port B is registered at a fixed
one-cycle latency, the adapter adds zero cycles on both the address and
read-data paths, and the CPU is held for the entire accelerator run. The last is
a correctness requirement rather than only a register-semantics one. The
post-route critical path in three of the six designs terminates at the port B
read register with 1.18 to 1.33 ns of margin, confirming the one-cycle contract
is physically realisable rather than assumed.

Remaining verification was kept to the regression suites needed to show the
integration is correct under the tested hazard and memory-access scenarios.
