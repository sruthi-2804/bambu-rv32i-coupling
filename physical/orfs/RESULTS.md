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
| logical equivalence | **passed**, no difference found |
| total runtime | 5,739 s wall, 21,710 s CPU (3.78x) |

Cell breakdown excluding fill, from the final report:

| class | count | area um^2 |
|---|---|---|
| sequential | 10,426 | 308,214 |
| multi-input combinational | 29,624 | 193,101 |
| clock buffer | 1,652 | 35,084 |
| tap | 22,701 | 28,403 |
| timing repair buffer | 2,206 | 19,082 |
| clock inverter | 635 | 5,310 |
| inverter | 253 | 950 |
| antenna diode | 241 | 603 |

Timing is met: WNS is 0.00 with worst slack positive, and both setup and hold
violation counts are zero. This is closure at 10 ns, not a projection from a
failing run.

Signoff checks that also passed: the power grid is fully connected on both VDD
and VSS with a worst IR drop of 0.01%, parasitic extraction completed over
44,829 nets, and GDS was written with every LEF cell matched to a GDS cell and
no orphan cells.

Logical equivalence passed at two points, both reporting "No difference was
found": after resizing and on the final netlist. Note what this does and does
not cover. It compares the post-synthesis netlist against the final one, so it
establishes that placement, routing, resizing and buffering did not change the
logic. It is not an RTL-to-netlist proof, so synthesis itself is still trusted
rather than formally verified. The RTL-level evidence is the Stage B and C
simulation results.

### Antenna violations, stated precisely

241 antenna diodes are present in the design. Those came from the global-route
antenna repair, which ran normally and drove its violation count from 283 to 0.

What was skipped is the *post-detailed-route* repair. Real routing differs from
the global estimate, so a fresh antenna check after detailed routing found 170
violations, and `SKIP_ANTENNA_REPAIR_POST_DRT=1` leaves them unrepaired. That
setting exists because OpenROAD crashes in that repair loop; the choice was
between a routed design with unrepaired antennas and no result at all.

Antenna violations are a fabrication-process concern, gate-oxide stress during
etch, normally fixed by diode insertion or layer hopping. The design is
functionally routed and DRC-clean; it is not antenna-clean, and the two are
kept separate rather than folded into "routed".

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

## c2_o0

Full flow completed. Same settings, same flow, same checks.

| quantity | value |
|---|---|
| die area | 1,653,670 um^2 |
| standard-cell area, excluding fill | 560,210 um^2 |
| of which sequential cells | 294,773 um^2 |
| instances, excluding fill | 64,452 |
| instance utilisation | 34.07% |
| **WNS** | **0.00 ns** |
| **worst slack** | **+1.24 ns (MET)** |
| setup / hold violations | **0 / 0** |
| **DRC violations** | **0** |
| antenna violations | 85, unrepaired |
| logical equivalence | **passed** |
| total power | 98.3 mW |
| **minimum clock period** | **8.757 ns** |
| **estimated Fmax** | **114.20 MHz** |

| n | cycles | latency at 8.757 ns |
|---|---|---|
| 1 | 12 | 105.1 ns |
| 8 | 47 | **411.6 ns** |
| 16 | 87 | **761.8 ns** |

## Comparison so far

| variant | min period | Fmax | n=8 cycles | n=8 ns | n=16 cycles | n=16 ns |
|---|---|---|---|---|---|---|
| c1_base | 8.818 ns | 113.41 MHz | 31 | 273.4 | 53 | 467.3 |
| c2_o0 | 8.757 ns | 114.20 MHz | 47 | 411.6 | 87 | 761.8 |

The two achieved periods differ by 0.7%. That is the structural prediction from
the Stage E audit holding up: the CPU and the accelerator share one clock, so
the period is set by the whole design rather than by the accelerator variant,
and the nanosecond ratio therefore tracks the cycle ratio almost exactly.

Ratio so far, two of four distinct variants: 1.51x at n=8 and 1.63x at n=16.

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
