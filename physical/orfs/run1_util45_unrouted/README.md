# c1_base, first attempt: synthesised and placed, did not route

Kept because the failure is a result, not a mishap. Settings were
`CORE_UTILIZATION = 45`, no cell padding, 10 ns constraint, Sky130HD TT 25C.

## What succeeded

| stage | outcome |
|---|---|
| synthesis | 515541 um^2, 43991 instances, **0 macros**, CHECK pass clean |
| floorplan | die 1149930 um^2, core 1140830 um^2 |
| placement | utilisation 47.1%, 0 violations |
| CTS | 0 violations, no setup or hold buffers needed |
| global route | **congestion reports empty**, antenna 283 -> 0 |
| timing at GRT | **WNS +1.347 ns**, TNS 0.0, 0 violating endpoints, no hold violations |

Worst endpoint was `ex_mem_alu_result[0]/D`, the ALU to EX/MEM path. Not the
port A read mux, which the Stage E findings had predicted would dominate.

## What failed

Detailed routing never converged.

| iteration | end violations | compute time |
|---|---|---|
| initial | 67974 | 27 min |
| 0 | 62245 | 27:10 |
| 1 | 53977 | 28:02 |
| 2 | stopped at ~52660 | partial |

About 13% fewer violations per iteration, where a converging route drops by
roughly an order of magnitude per iteration. Extrapolating, zero was around 45
iterations and 21 hours of compute away, with no guarantee of reaching it.

## Diagnosis

Pin access, not congestion. Global route found no congestion at all and timing
had over a nanosecond of slack, so the problem is local: 8192 of the design's
10426 flip-flops are the 256x32 data memory, and the detail router cannot reach
cell pins inside blocks that dense. Raising `SYNTH_MEMORY_MAX_BITS` to 16384
did not help, because with no RAM macro library in the platform there is nothing
to map the array onto; `instance__count__macros` is 0 at every stage.

## Two corrections to earlier reporting

Local Yosys 0.33 estimated 714544 um^2; ORFS with Yosys 0.45 gives 515541, so
the local pre-flight figures are upper bounds, not predictions.

An apparent five-hour stall partway through iteration 2 was the laptop
suspending overnight, not the router hanging. Process CPU time was 4h26m
against 6h41m elapsed, and the gap matches the log gap. Comparing CPU time to
wall time is the check that distinguishes the two.

## What changed for the second attempt

`CORE_UTILIZATION` 45 -> 30, plus `CELL_PAD_IN_SITES_GLOBAL_PLACEMENT` and
`..._DETAIL_PLACEMENT` set to 1 site, which is the value used by the one ORFS
design that sets them. Applied to the shared template so all five variants stay
identical. If this still does not route, the finding is that 256x32 of
flip-flops is not routable on Sky130HD at any sensible density, which makes the
case for a real SRAM macro or a shallower memory concrete.
