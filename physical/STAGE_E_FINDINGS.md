# Stage E: physical implementation audit and synthesis

Status: **synthesis validated, place-and-route blocked.** Post-route area, WNS,
minimum period and Fmax are not reported here because the tool to produce them
is not built on this machine. No figure in this file is estimated or inferred.

## 1. Toolchain audit

| item | state |
|---|---|
| OpenROAD-flow-scripts | cloned at `~/OpenROAD-flow-scripts` |
| `openroad` binary | **absent**; `tools/install/` does not exist |
| `tools/OpenROAD/src` | **empty**, nested submodules not initialised |
| Yosys | 0.33, system install, working |
| Sky130HD liberty / LEF / GDS | present under `flow/platforms/sky130hd/` |
| Sky130 SRAM macros | present under `flow/platforms/sky130ram/` |
| Docker | available |

Place-and-route therefore cannot run until OpenROAD is built or pulled. Yosys
synthesis against the Sky130HD liberty does run, which is what this stage used.

## 2. The memory does not become an SRAM macro

Measured, for all five variants: `Number of memories: 0`. Nothing was inferred
as RAM; both arrays are flip-flops.

The available macros are `sky130_sram_1rw1r_{44x64, 64x256, 80x64, 128x256}_8`.
None of them fits this memory, for three independent reasons:

1. **Port A reads combinationally.** The MEM stage consumes load data in the
   same cycle it drives the address. Every one of these macros has a
   synchronous read. Mapping port A to a macro would require adding a pipeline
   stage to the CPU's memory path.
2. **Two write ports.** `1rw1r` gives one read-write port and one read-only
   port. Port B can write, even though the dot-product kernel never does.
3. **No 32-bit-wide part.** The closest are 64x256 and 128x256, which would
   waste half or three quarters of each row.

Removing the reset clear in Stage A was necessary for RAM inference but is not
sufficient, which is what the audit was asked to check. The blocking property
is the asynchronous read port, not the reset.

### Correction: a generated macro is possible, a shipped one is not

An earlier version of this section concluded that flip-flops were unavoidable.
That was too strong, and the correction came from ORFS itself. Synthesis refuses
by default to blast a memory larger than 4096 bits into flops:

```
ERROR: Memories over SYNTH_MEMORY_MAX_BITS=4096, which would go into
flip-flops: riscv_cpu/dmem_inst.memory 256 x 32 = 8192. Put them in macros
(AUTO_MEMORIES, fakeram), mock them (SYNTH_MOCK_LARGE_MEMORIES=1) or raise
the limit.
```

All three options exist in this tree. `tools/FakeRAM2.0/` is present and
generates abstract macros at arbitrary dimensions, and the flow Makefile
supports `AUTO_MEMORIES=1` plus `AUTO_MEMORIES_REGFILES` with `--regfile-spec`,
which exists precisely for arrays that cannot be an SRAM because they are
multi-ported or read asynchronously.

So the accurate statement is narrower than the original claim: **none of the
macros shipped with the platform fits**, for the three reasons above. Whether a
*generated* register-file macro can serve a dual-port array with a
combinational read has not been tested here. The current runs keep the memory
as flip-flops by raising the limit, which is recorded in the config rather than
passed on the command line.

## 3. `--disable-reg-init-value` is not indicated

Nine `init` attributes survive into the mapped netlist. They were inspected
rather than assumed:

- `controller_dot_product._present_state`, `init = 22'h000001`. The FSM also
  has `if (reset == 1'b0) _present_state <= S_0;` and `S_0` is that same value,
  so the init is redundant and the state is properly reset.
- The remaining eight are `reg_out1` in Bambu's `register_STD`, `register_SE`
  and `flipflop_AR` primitives, all `init = 0`. `flipflop_AR` resets properly.

`register_STD` and `register_SE` are the interesting case. Both take a `reset`
input port and **never reference it**:

```verilog
reg [BITSIZE_out1-1:0] reg_out1 = 0;
always @(posedge clock)
    reg_out1 <= in1;
```

This is the same shape as the dead `M_DataRdy` input found in Stage A: a port
that exists and does nothing. Their power-up state comes only from the `= 0`
initialiser. Passing `--disable-reg-init-value` would therefore *remove* the
only thing defining it, not fix anything, so the flag is not used and the
verified RTL is not regenerated. Regenerating would also invalidate the Stage A
to Stage D verification and require repeating it.

The real question these dead reset ports raise is whether the datapath is
correct when those registers power up at arbitrary values. The FSM is reset, so
the schedule should write each datapath register before reading it, but that is
an argument rather than evidence. See the next-experiment section.

## 4. Synthesis results, Sky130HD, TT 25C 1.8V

Yosys `synth` then `dfflibmap` and `abc` against
`sky130_fd_sc_hd__tt_025C_1v80.lib`. Identical CPU, memory, adapter and file
list for every variant; only the accelerator RTL changes.

| variant | cells | total area um^2 | data memory um^2 | memory share | logic area um^2 |
|---|---|---|---|---|---|
| c1_base | 59078 | 714544 | 480179 | 67% | 234365 |
| c2_o0 | 46193 | 601103 | 480174 | 80% | 120928 |
| c3_nochain | 60039 | 729188 | 477634 | 66% | 251554 |
| c4_serial | 59078 | 714544 | 480179 | 67% | 234365 |
| c5_fastclk | 50616 | 651291 | 480169 | 74% | 171122 |

Two things follow directly.

**c4_serial is identical to c1_base in cells and area, to the digit.** It was
already shown to be a behavioural duplicate in Stage D; it is now a physical
duplicate too. Four distinct configurations remain, which is exactly the
required number with no spare.

**The data memory is a fixed cost of about 480,000 um^2 regardless of variant**,
varying by less than 6 um^2 across five builds, and is 66 to 80 percent of the
design. The accelerator differences live entirely in the remaining logic, where
the spread is 251554/120928 = 2.08x.

The 256-word by 32-bit array is 8192 bits; at roughly 58 um^2 per mapped flop
including its share of muxing, that is the 480,000 um^2.

A note on the netlist being non-empty at all: `riscv_cpu` originally had only
`clk` and `reset` as ports, so synthesis correctly optimised the entire core
away and returned 0 cells with exit status 0. `riscv_cpu_synth_top.sv` exists
to prevent exactly this but taps signals hierarchically from the parent, which
Vivado accepts and Yosys does not. Stage E added real observability output
ports to the V2 core instead. Stage B (6 suites) and Stage C (15 suites) were
re-run afterwards and both still pass with unchanged CPI.

## 5. What is blocked, and what it needs

Not reportable without a working OpenROAD: post-route area, WNS, minimum clock
period, Fmax, and therefore integrated latency in nanoseconds and any verdict on
the 2x requirement.

To unblock, one of:

- build ORFS from source: `cd ~/OpenROAD-flow-scripts && git submodule update
  --init --recursive && ./build_openroad.sh --local`, a long heavy build
- use the prebuilt image: `docker pull openroad/orfs:latest`

## 6. Latency in nanoseconds: the framework and the prediction

Integrated latency is `issue_retire_cycles * T`, where `T` is the post-route
clock period. The CPU and the accelerator share one clock, so `T` is set by the
whole design's critical path, not the accelerator's.

That matters for the comparison. The accelerator variants differ in their own
schedules, but the likely critical path is the CPU's port A read: a 256-to-1
combinational mux over the flop array feeding the MEM stage in the same cycle.
If that path dominates, `T` is close to equal across variants and the
nanosecond ratio collapses onto the cycle ratio already measured, 1.58x at n=8
and 1.64x at n=16, which would **not** meet 2x.

This is a prediction from the area and structure, not a result. It is falsified
if STA shows the accelerator's own paths dominating in some variant; c5_fastclk
was built for a 5 ns target and is the most likely to differ.

## 7. Bottleneck, with evidence

The dot product loads two words per multiply-accumulate, an arithmetic
intensity of 0.5 MAC per word. With one 32-bit channel and one word per cycle,
`2n` cycles is a hard floor no HLS option can cross.

Measured accelerator cycles against that floor at n=16, where the floor is 32:

| variant | accel cycles | cycles / floor |
|---|---|---|
| c1_base, c4_serial | 47 | 1.47 |
| c5_fastclk | 67 | 2.09 |
| c3_nochain | 73 | 2.28 |
| c2_o0 | 81 | 2.53 |

Every variant sits between 1.47x and 2.53x of a floor set by the memory
interface. The scheduling options move a variant within that band; they cannot
widen the band, because each must still issue `2n` reads on one channel. That
is why the spread converges to about 1.7x once n is large enough for the reads
to dominate the fixed overhead, and why it is 3.33x at n=1 where overhead, not
bandwidth, dominates.

The bottleneck is the single 32-bit channel, not the generated schedule.

## 8. Evidence-based next experiment

Two candidates, in order of defensibility.

**A structurally different kernel, keeping the interface fixed.** The
proposal fixes one 32-bit channel, so the way to get real latency spread is a
kernel whose arithmetic intensity is high enough that scheduling choices change
the compute-to-load ratio. A small matrix-vector product reuses each loaded
vector element across every row, giving intensity proportional to the row
count instead of 0.5, so unrolling and chaining change the critical resource
from the channel to the datapath. The dot-product measurements above are the
evidence that the current kernel cannot show this.

**An X-propagation check on the dead reset ports.** Independent of latency, the
`register_STD` and `register_SE` primitives rely entirely on an initialiser for
their power-up state. Simulating the design in a four-state simulator with
those registers forced to X at time zero would settle whether the FSM reset is
sufficient. Icarus Verilog is already installed and handles four-state
simulation; Verilator does not.

Not done, deliberately: adding delays, padding schedules, or changing the
channel count or width to manufacture a spread. The channel configuration is
part of the research architecture and changing it silently would misrepresent
the result.
