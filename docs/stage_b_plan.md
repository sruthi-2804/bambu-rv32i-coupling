# Stage B plan: moving DOTACC from ID interception to EX-stage blocking

No RTL is written from this plan until a V2 accelerator has passed
`feasibility/stage_d/verify_variants.sh`. Line numbers refer to
`integration/cpu/riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv`
and `integration/cpu/accel_blocking_controller.sv` as committed at `f355ba1`.

## 1. Why the original three-cycle DRAIN exists

The controller does not hardcode a drain length. `S_DRAIN` waits on one signal:

```systemverilog
S_DRAIN: begin
    if (!older_busy)
        next_state = S_LAUNCH;
end
```

and the pipeline defines that signal as (riscv_cpu.sv:328)

```systemverilog
.older_busy (id_ex_valid || ex_mem_valid || mem_wb_valid),
```

Three valid bits, one per pipeline register downstream of ID. The three cycles
are the depth of the pipeline behind the DOTACC instruction, not a magic number.

While the controller holds the CPU it asserts both `cpu_hold` and `cpu_bubble`.
These do different things:

- `cpu_hold` freezes the PC (line 244) and the IF/ID register (line 271), so
  DOTACC stays parked in IF/ID and nothing younger advances.
- `cpu_bubble` forces `id_ex_valid <= 1'b0` (lines 435-437), so DOTACC itself
  never enters EX and an empty slot is pushed into the pipeline instead.

Because only the ID/EX *input* is killed, the instructions already in flight keep
shifting down: ID/EX to EX/MEM, EX/MEM to MEM/WB, MEM/WB retires. One valid bit
clears per cycle, so from a full pipeline `older_busy` falls after exactly three.

Measured, not assumed. Driving the unmodified controller with a model of those
three valid bits updated exactly as lines 435-437 and the EX/MEM and MEM/WB
registers update them:

```
 t  state   older_busy  id_ex ex_mem mem_wb  start
 0  DRAIN   1           0     1      1       0
 1  DRAIN   1           0     0      1       0
 2  DRAIN   0           0     0      0       0
 3  LAUNCH  0           0     0      0       1
S_DRAIN lasted 3 cycles from a full pipeline
```

### What the drain is actually for

Three separate correctness obligations, which is why it cannot simply be deleted:

**Register operands.** V1 feeds the accelerator straight from the register
file's combinational read ports (lines 766-767):

```systemverilog
.a(read_data_1),
.b(read_data_2),
```

There is no forwarding on that path. If an older instruction still in flight
writes `rs1` or `rs2`, those reads are stale. Draining until every older
instruction has written back is what makes them correct — the drain substitutes
for forwarding.

**Older stores.** The accelerator reads the same memory the CPU writes. A store
in EX/MEM has not yet committed its write, so it must retire before the
accelerator starts or the accelerator reads pre-store data.

**The register write port.** The accelerator's result is muxed into the single
register-file write port (lines 342, 353-354). An older instruction writing back
in the same cycle would collide.

## 2. Why ID interception cannot carry the V2 contract

Under the proposal, `rs1` holds a *pointer to an argument block* and `rs2` holds
the element count. The base addresses of A and B are not in registers at all;
they are in memory at `[rs1]` and `[rs1+4]`. Satisfying that contract requires
the CPU to perform loads, which the ID stage cannot do.

Two further reasons EX is the right stage:

- **Non-speculative by construction.** Branches resolve in EX (lines 241-242).
  A DOTACC sitting in ID may be on a wrongly fetched path, which is why
  `custom_valid` has to carry `&& !control_flush` today (line 326). By the time
  an instruction occupies EX, every older branch has already resolved and
  flushed. That guard becomes unnecessary.
- **Forwarded operands are available.** `forwarded_rs1_data` and
  `forwarded_rs2_data` (lines 586-596) are the correct EX-stage operand values
  with forwarding applied, so operand correctness no longer depends on draining.

## 3. Target design

### 3.1 Detection

Carry the existing decode output into the pipeline as a new bit `id_ex_accel`,
set from `accel_instr` alongside the other ID/EX control bits, and redefine

```systemverilog
custom_valid = id_ex_valid && id_ex_accel
```

`control_unit.sv` already sets `accel_instr = 1'b1` for opcode `0001011`
(line 178) and leaves `reg_write` at its default of `1'b0`, verified in the
`default` arm at lines 170-172. DOTACC therefore never writes `rd` through the
normal path, so the controller's commit cannot double-write. No decoder change
is needed.

### 3.2 Holding, not bubbling

This is the significant behavioural difference from V1 and the main source of
risk. V1 bubbles DOTACC out of ID/EX immediately. An EX-stage design cannot: if
`cpu_bubble` clears `id_ex_valid`, then `custom_valid` deasserts and the FSM
loses the instruction it is working on.

The controller therefore latches what it needs on entry — `id_ex_rd`,
`forwarded_rs1_data`, `forwarded_rs2_data` — and the pipeline freeze becomes:

- PC and IF/ID: held (as today, via `cpu_hold`)
- ID/EX: held rather than bubbled, so DOTACC stays in EX
- a single bubble injected only in the final commit cycle, to retire DOTACC
  without letting it execute as an ordinary instruction

Younger instructions sit in IF and IF/ID and never reach EX, because ID/EX is
frozen holding DOTACC.

### 3.3 Argument block

```
[rs1 + 0]  base address of A
[rs1 + 4]  base address of B
[rs1 + 8]  result address - reserved, unused by this kernel
```

The dot product returns a scalar in `rd`, so no result address is read. The
field stays defined in the layout so a future kernel that writes a vector result
does not have to change the contract.

The fetch uses CPU port A, which has a combinational read (one address per
cycle, data valid the same cycle), so two words take two cycles. Port A's
address and read-enable inputs currently come straight from the MEM stage
(lines 730-735); Stage B muxes the controller's address in while DOTACC is
active. The CPU is held during this, so the mux cannot conflict with a
MEM-stage access.

Decisions to document rather than discover later:

- a misaligned `rs1` (low two bits non-zero) is an error, not silently masked
- an argument block outside the data memory range is an error
- `rs2 == 0` completes with `rd = 0` without starting the accelerator
- the argument block is read once per DOTACC, before launch, and not re-read

### 3.4 Older stores, and why the drain gets shorter

With DOTACC in EX, only two pipeline registers hold older instructions, so

```systemverilog
older_busy = ex_mem_valid || mem_wb_valid
```

and the drain bound falls from three cycles to two.

What matters for the accelerator is `ex_mem_valid`. A store commits its write on
the clock edge out of EX/MEM (`data_mem_write_enable = ex_mem_valid &&
ex_mem_mem_write`, line 720), so once `ex_mem_valid` is clear every older store
has landed in memory. That is the condition the argument fetch and the
accelerator launch must wait for.

`mem_wb_valid` only matters for the register write port, and the accelerator
runs for at least 17 cycles, so MEM/WB has long since retired by commit time. It
therefore gates the commit, not the launch. This is a deliberate, small
optimisation over V1, which waited for everything before launching.

### 3.5 FSM

```
S_IDLE      custom_valid                  -> S_DRAIN
S_DRAIN     !ex_mem_valid                 -> S_ARG0      (older stores visible)
S_ARG0      read [rs1],   latch A base    -> S_ARG1
S_ARG1      read [rs1+4], latch B base    -> S_LAUNCH
S_LAUNCH    assert accel_start one cycle  -> S_WAIT
S_WAIT      accel_done, latch result      -> S_COMMIT
S_COMMIT    write rd, release, one bubble -> S_IDLE
```

`S_ARG0`/`S_ARG1` are the only new states. `S_LAUNCH`, `S_WAIT` and `S_COMMIT`
keep their V1 behaviour, so the parts of the controller already covered by
`tb_accel_blocking_controller.sv` are unchanged.

### 3.6 What gets removed

V1 wires the accelerator's ready input to a constant (line 776):

```systemverilog
.M_DataRdy(2'b11)
```

Both channels permanently ready, which is exactly the unverified hardcoded value
the research brief forbids. Stage B replaces the V1 two-channel accelerator and
its 16-word scratchpad with the single-channel accelerator driven through the
verified `bambu_mem_adapter`, whose `m_datardy` is generated from an actual
access and whose timing was measured in Stage A.

The scratchpad disappears with it, satisfying "no independent accelerator
scratchpad in the final architecture".

## 4. Risks

| risk | why it matters | how it is caught |
|---|---|---|
| Holding ID/EX instead of bubbling is new control behaviour | could deadlock or let DOTACC execute twice | directed test asserting exactly one `accel_start` per DOTACC, and that `rd` is written once |
| Port A mux sits on the MEM-stage critical path | may cost Fmax in Stage E | compare Fmax against the V1 baseline in Stage E, report both |
| Argument fetch reads stale memory if the drain condition is wrong | silent wrong answer | test with a store to the argument block immediately before DOTACC |
| Accelerator run corrupted by any port A activity | silent wrong answer, no hang (Stage A finding) | assertion that port A is idle whenever the accelerator is running |

## 5. Test plan

Written before the RTL, run against it after:

1. one `accel_start` per DOTACC, and `rd` written exactly once
2. back-to-back DOTACC instructions
3. store to the argument block in the instruction immediately before DOTACC
4. store to the operand arrays immediately before DOTACC
5. DOTACC with `rd = x0` (write must be discarded)
6. DOTACC immediately after a taken branch, and in the delay shadow of one
7. load-use hazard on `rs1` immediately before DOTACC
8. `rs2 = 0`, `rs2 = 1`, and a count matching the Stage D sweep
9. misaligned and out-of-range argument block
10. assertion: port A idle for the whole accelerator run
11. the full V1 regression, re-run unchanged

The existing V1 suites stay runnable throughout; Stage B work goes in a separate
tree so `integration/cpu/` keeps reproducing the measured V1 baseline.
