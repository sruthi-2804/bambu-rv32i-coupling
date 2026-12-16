# Stage D: accelerator configurations

Four configurations are required, with at least a 2x spread in **integrated**
latency in nanoseconds. Five are generated here so one can be dropped if it
turns out to be a duplicate of another in everything that matters.

## What is held constant

Every configuration keeps `--channels-type=MEM_ACC_11` and a 32-bit data path.
The external memory interface, channel count and access width are therefore
identical across the comparison, and only the internal architecture changes.
This matters because the whole point of the shared-memory design is that one
adapter drives any variant; a variant that changed the channel count would not
be comparable, and `check_interface.sh` rejects it.

The kernel is `src/dot_product_n.c`, which takes the element count as an
argument so `DOTACC` can pass it in `rs2`. The generated top therefore has ports
`a`, `b` and `n`. `src/dot_product.c` (count fixed at 8) is kept unchanged for
reproducing V1.

## The configurations

| name | what it changes | why it should move latency |
|---|---|---|
| `c1_base` | `-O2`, 10 ns | reference point |
| `c2_o0` | `-O0`, 10 ns | less aggressive front-end optimisation, so more operations survive into the schedule |
| `c3_nochain` | `--no-chaining --do-not-chain-memories` | forbids combining operations into one cycle, lengthening the schedule in cycles |
| `c4_serial` | `--serialize-memory-accesses` | forces memory accesses into a strict sequence instead of overlapping them |
| `c5_fastclk` | `-O3`, 5 ns, `--speculative-sdc-scheduling` | a tighter clock target forces more pipeline stages, trading cycles for period |

These are latency knobs chosen for a **memory-bound** kernel. Loop unrolling was
not used as a primary lever: with a single 32-bit channel, unrolling cannot
issue more than one word per cycle, so it tends to change resource count more
than latency. Whether these five actually produce a 2x spread is an open
question the measurement answers; see "Expected difficulty" below.

Every flag was taken from `logs/help.txt` for this exact Bambu build
(PandA 2024.10) rather than assumed.

## Running it

Bambu cannot be launched from the assistant's sandbox, so step 1 is manual.

```sh
./generate_configs.sh print        # exact command lines, run nothing
./generate_configs.sh              # generate all five
./generate_configs.sh c3_nochain   # just one
./verify_variants.sh               # verify every generated variant
./verify_variants.sh selftest      # check the harness itself, no variants needed
```

`generate_configs.sh` writes only inside `stage_d/<config-name>/`. It reads
`src/` and does not modify the verified V1 accelerator in
`../bambu_single_channel_test/` or the Stage A RTL in `../shared_memory/`.

## What verify_variants.sh checks

1. **Interface** — the top is `(a, b, n)` over exactly one 32-bit memory
   channel, with the port widths the adapter expects. A variant that fails this
   is not simulated at all.
2. **Function** — the right answer at n = 1, 2, 3, 7, 8, 9, 16, with operands
   that reached memory only through CPU stores on port A. The expected value is
   computed from the values written, not from a table; n = 8 is additionally
   anchored against the known result 240. Counts above 8 run past the point
   where `b` goes negative, which a fixed-length accelerator cannot accidentally
   get right.
3. **Address translation** — n = 8 repeated with the accelerator addressing
   base 0x40000000.
4. **Actual read latency tolerated** — measured by sweeping 1 to 8 cycles, not
   assumed.

Check 4 is the one that must not be skipped. Stage A established that the V1
accelerator ignores `M_DataRdy` and is statically scheduled against a one-cycle
memory. That is a property of the generated schedule, not of the interface, so
a different scheduling or chaining option could plausibly produce a different
fixed latency. A mismatch is silent: wrong answer, no hang, no error flag. The
script therefore reports the measured set and fails if the one cycle the shared
memory provides is not in it.

## Two numbers that must not be confused

`generate_configs.sh` prints the cycle count Bambu reports in
`bambu_results_0.xml`. That is the **standalone HLS** figure, measured against
Bambu's own testbench memory model. It is not the integrated latency the 2x
requirement is about.

`verify_variants.sh` prints cycles from `start_port` to `done_port` with the
accelerator attached to the real shared memory. That is closer, but still not
the integrated figure: it excludes the CPU-side argument-block fetch and the
pipeline drain, which Stage B adds.

Latency in nanoseconds also depends on the achieved clock period, which comes
from Stage E, not from `--clock-period`. A configuration asking for 5 ns has
not been shown to run at 5 ns.

## Expected difficulty

With one 32-bit channel and a one-cycle memory, this kernel needs 2n reads and
is bound by them, so all five configurations may land within well under 2x of
each other. The user's instruction is to measure first and report the floor as a
finding if it appears, rather than reaching for a different kernel pre-emptively.
If the spread is genuinely bounded by the channel, the evidence for that is the
measured per-variant read count and cycle count, which `verify_variants.sh`
already records for every run.

## Verification status

Recorded from actual runs, not expected results.

Harness self-test against the verified V1 accelerator
(`./verify_variants.sh selftest`): **PASS**.

- n = 8 gives 240 in 17 cycles, 16 port-B reads
- n = 4 is rejected, confirming the harness does not pass at an element count
  the accelerator cannot honour
- read latencies tolerated out of 1..8: **[1] only**

The latency result independently reproduces Stage A's finding through a
different testbench: latencies 1, 2, 3, 4 give 240, 294, 224, 262, so a
mis-timed memory corrupts the result rather than stalling.

No V2 variant has been generated yet, so no variant has been verified. The V1
accelerator deliberately fails check 1 (it has no `n` port), which is what
confirms the interface check detects a missing argument rather than passing
everything.
