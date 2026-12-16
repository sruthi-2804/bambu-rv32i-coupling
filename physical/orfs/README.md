# Stage E: OpenROAD physical implementation of the V2 design

Reuses the existing `~/OpenROAD-flow-scripts` tree and the `openroad/orfs:latest`
image. Nothing is installed or rebuilt.

This implements **our** V2 RV32I + Bambu DOTACC design. The Ibex reference run in
the same tree is a separate design and its numbers are not reused here for
anything.

## What is configured

`install.sh` writes one ORFS design per accelerator variant from a single
template, so settings are identical by construction:

| setting | value | why |
|---|---|---|
| platform | sky130hd | as specified |
| corner | TT 25C 1.8V | the platform's `sky130_fd_sc_hd__tt_025C_1v80.lib` |
| top module | `riscv_cpu` | the integrated CPU + adapter + accelerator |
| clock period | 10.0 ns | the `--clock-period=10` four of five variants were generated for |
| core utilisation | 45% | matches the `sky130hd/riscv32i` reference, the closest analogue |
| `PLACE_DENSITY_LB_ADDON` | 0.2 | same reference |
| `SETUP_REPAIR_PHASES` | PARALLEL_EVAL | same reference |

`c5_fastclk` was generated for 5 ns but is still constrained at 10 ns, because
the comparison needs identical constraints and the CPU and accelerator share one
clock. Constraining at the HLS target also tests whether the integrated design
actually meets the assumption the HLS scheduler was given.

## Memory implementation, stated plainly

The data memory is **256 words x 32 bits of standard-cell flip-flops**, not an
SRAM macro. This is a measured outcome, not an oversight: Yosys reports zero
memories inferred, and none of the available `sky130_sram_1rw1r_*` macros fits,
because port A reads combinationally while every macro has a synchronous read,
port B can write so two write ports are needed, and there is no 32-bit-wide
part. See `../STAGE_E_FINDINGS.md` section 2.

Consequence for these runs: the memory is about 480,000 um^2, two thirds of the
cell area, and is the same in every variant to within 6 um^2. Expect a large die
and a long route.

## RTL is ASIC-synthesizable

Checked before configuring, so no RTL changes and no re-verification were
needed:

- `check -assert` on the elaborated design passes: no latches, no combinational
  loops, no multiply-driven nets
- the exact installed file list synthesizes to a non-empty netlist, 68375 cells
  pre-techmap
- `--disable-reg-init-value` is not used; all nine surviving init attributes were
  inspected and none requires it (`../STAGE_E_FINDINGS.md` section 3)
- `DMEM_SIM_CLEAR_ON_RESET` is never defined for synthesis, so the simulation
  only reset clear is absent and the memory port list has no reset

## Running it

Install the design, then run one variant first.

```sh
cd ~/bambu_rv32i/physical/orfs
./install.sh c1_base

cd ~/OpenROAD-flow-scripts
docker run --rm -it -v $PWD:/OpenROAD-flow-scripts -w /OpenROAD-flow-scripts/flow \
  openroad/orfs:latest \
  bash -c 'source ../env.sh && make DESIGN_CONFIG=./designs/sky130hd/rv32i_dotacc_c1_base/config.mk'
```

Read the result:

```sh
cd ~/OpenROAD-flow-scripts/flow
cat logs/sky130hd/rv32i_dotacc_c1_base/base/6_report.log
grep -E "wns|tns|area|utilization" reports/sky130hd/rv32i_dotacc_c1_base/base/*.rpt
```

Once that completes, the remaining four:

```sh
cd ~/bambu_rv32i/physical/orfs && ./install.sh
cd ~/OpenROAD-flow-scripts
for v in c2_o0 c3_nochain c4_serial c5_fastclk; do
  docker run --rm -v $PWD:/OpenROAD-flow-scripts -w /OpenROAD-flow-scripts/flow \
    openroad/orfs:latest \
    bash -c "source ../env.sh && make DESIGN_CONFIG=./designs/sky130hd/rv32i_dotacc_$v/config.mk"
done
```

`c4_serial` is a confirmed duplicate of `c1_base` in both behaviour and mapped
area, so it can be skipped if runtime matters; it is included only as a control
that the flow is deterministic.

## How the numbers will be reported

| quantity | source |
|---|---|
| post-route area | `6_report.log` design area |
| WNS | `6_report.log` worst setup slack at the 10 ns constraint |
| minimum clock period | `10.0 - WNS` ns |
| estimated Fmax | `1 / minimum clock period` |
| implementation status | routed with zero DRC violations, or not |

**A negative WNS is a timing violation, not closure.** If a variant reports
negative slack at 10 ns, that is recorded as "routed, timing not met at 10 ns",
with the minimum period stated as the period at which it would close. This is
the same derivation behind the Ibex reference figures in this tree, where WNS
-0.26 ns at an 8.0 ns target gives 8.26 ns and 121.12 MHz. It is a projection
from a failing run, and it is labelled as such rather than called closure.

## Integrated latency in nanoseconds

`latency_ns = issue_retire_cycles * minimum_clock_period`, using the cycle
counts already measured inside the V2 CPU in Stage D:

| variant | n=1 | n=8 | n=16 |
|---|---|---|---|
| c1_base | 14 | 31 | 53 |
| c2_o0 | 12 | 47 | 87 |
| c3_nochain | 26 | 49 | 79 |
| c4_serial | 14 | 31 | 53 |
| c5_fastclk | 17 | 41 | 73 |

Each variant uses its own measured period. If synthesis or timing work changes
functional behaviour, the Stage B, C and D measurements are re-run before these
numbers are used.
