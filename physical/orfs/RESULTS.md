# Stage E: post-route results, Sky130HD

Settings identical for every variant: TT 25C 1.8V, 10 ns constraint,
`CORE_UTILIZATION=30`, 1-site cell padding on global and detail placement,
`SYNTH_MEMORY_MAX_BITS=16384`, `SKIP_ANTENNA_REPAIR_POST_DRT=1`.

Reporting convention, fixed before the runs: minimum period is `10.0 - worst
slack`, estimated Fmax is its reciprocal, and a negative WNS would be recorded
as "routed, timing not met" rather than as closure.

## c1_base

Full flow completed through GDS.

| quantity | value |
|---|---|
| die area | 1,723,720 um^2 (1.72 mm^2) |
| core area | 1,714,000 um^2 |
| standard-cell area, excluding fill | 590,748 um^2 |
| of which sequential cells | 308,214 um^2, 10,426 flops |
| macros | **0** |
| instances, excluding fill | 67,738 |
| instance utilisation | 34.47% |
| **WNS** | **0.00 ns** (no negative slack) |
| **worst slack** | **+1.18 ns (MET)** |
| setup / hold violations | **0 / 0** |
| TNS setup / hold | 0 / 0 |
| **DRC violations** | **0** (report file empty) |
| antenna violations | **170, unrepaired** |
| clock skew | 0.146 ns |
| total power | 99.6 mW |
| worst IR drop | 0.18 mV |
| **minimum clock period** | **8.818 ns** |
| **estimated Fmax** | **113.41 MHz** |

Timing is met: WNS is 0.00 with worst slack positive, and both setup and hold
violation counts are zero. This is closure at 10 ns, not a projection from a
failing run.

The 170 antenna violations are the deliberate cost of
`SKIP_ANTENNA_REPAIR_POST_DRT=1`. OpenROAD crashes in the antenna-repair
re-route, so the choice was between a routed design with unrepaired antennas
and no result at all. They are a fabrication-process concern, gate-oxide
stress during etch, normally fixed by diode insertion or layer hopping. The
design is functionally routed and DRC-clean; it is not antenna-clean, and that
has to stay visible in the report rather than be folded into "routed".

Sequential cells are 52% of the non-fill cell area, which is the 256x32
flip-flop data memory showing up exactly where the earlier synthesis estimate
said it would.

## Integrated DOTACC latency

`latency = issue_retire_cycles * minimum_clock_period`, using the cycle counts
measured inside the V2 CPU in Stage D and this variant's achieved period.

| n | cycles | latency at 8.818 ns |
|---|---|---|
| 1 | 14 | 123.5 ns |
| 8 | 31 | **273.4 ns** |
| 16 | 53 | **467.3 ns** |

## Remaining variants

c2_o0, c3_nochain and c5_fastclk still to run. c4_serial is a confirmed
duplicate of c1_base in both measured cycle counts and mapped area, so it is a
determinism control rather than a distinct configuration.

No 2x assessment is possible from one variant.

## Route convergence, for the record

The design did not route at `CORE_UTILIZATION=45` without cell padding: 67,974
violations falling only ~13% per iteration at 28 minutes each. At 30% with
1-site padding it converged in 14 iterations and 1h29m:

```
53352 -> 48122 -> 36547 -> 33934 -> 7336 -> 2264 -> 835 -> 313 -> 117 -> ... -> 0
```

The run was repeated after the antenna crash and reproduced the sequence
exactly, iteration for iteration, confirming the flow is deterministic.
