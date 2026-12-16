#!/usr/bin/env bash
# Stage D: generate the accelerator configurations.
#
# Run this yourself; the Bambu AppImage cannot be launched from the assistant's
# sandbox. From this directory:
#
#     ./generate_configs.sh            # all configurations
#     ./generate_configs.sh c3_nochain # just one
#
# Prerequisites already satisfied on this machine (see notes in README):
#   - libtinfo5 installed (tools/libtinfo5_*.deb)
#   - gcc-multilib installed, needed by the co-simulation build
#   - --tb-param-size is mandatory for pointer arguments, otherwise Bambu
#     cannot size the testbench arrays
# If a run fails, read HLS_output/simulation/testbench.log rather than the
# generic error Bambu prints at the end.
#
# Every configuration deliberately keeps --channels-type=MEM_ACC_11 and a
# 32-bit data path, so the external memory width and channel count are constant
# across the comparison and only the internal architecture changes. The V2
# kernel takes the element count as an argument, so the generated top has ports
# a, b and n.

set -u

# Absolute paths: each configuration is built in its own subdirectory, so
# anything relative would resolve one level too shallow.
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)

BAMBU=${BAMBU:-$REPO/tools/bin/bambu}
SRC=$REPO/src/dot_product_n.c
TB=$REPO/src/main_n.c
INC=$REPO/src

COMMON="-I$INC --top-fname=dot_product --channels-type=MEM_ACC_11"
SIM="--generate-tb=$TB --tb-param-size=a:32,b:32 --simulate --simulator=VERILATOR --no-clean"

# name|description|extra bambu flags
CONFIGS=(
  "c1_base|baseline, default scheduling and chaining|-O2 --clock-period=10"
  "c2_o0|low optimisation level|-O0 --clock-period=10"
  "c3_nochain|chaining disabled, loads and stores not chained|-O2 --clock-period=10 --no-chaining --do-not-chain-memories"
  "c4_serial|memory accesses serialised via virtual use-def chains|-O2 --clock-period=10 --serialize-memory-accesses"
  "c5_fastclk|tighter clock target with speculative SDC scheduling|-O3 --clock-period=5 --speculative-sdc-scheduling"
)

want=${1:-all}
rc_total=0

for entry in "${CONFIGS[@]}"; do
    IFS='|' read -r name desc flags <<<"$entry"
    [ "$want" = all ] || [ "$want" = "$name" ] || continue

    echo "=============================================================="
    echo "$name: $desc"
    echo "  flags: $flags"
    echo "=============================================================="

    rm -rf "$HERE/$name"
    mkdir -p "$HERE/$name"
    (
        cd "$HERE/$name" || exit 1
        # shellcheck disable=SC2086
        "$BAMBU" $COMMON $flags $SIM "$SRC" >bambu.log 2>&1
    )
    rc=$?

    if [ $rc -ne 0 ]; then
        echo "  BAMBU FAILED (rc=$rc) -- see $name/bambu.log"
        [ -f "$name/HLS_output/simulation/testbench.log" ] && \
            tail -20 "$name/HLS_output/simulation/testbench.log"
        rc_total=1
        continue
    fi

    if grep -q "^PASS" "$name/HLS_output/simulation/testbench.log" 2>/dev/null; then
        echo "  co-simulation PASS"
    else
        echo "  co-simulation did NOT report PASS -- check $name/HLS_output/simulation/testbench.log"
        rc_total=1
    fi

    # Standalone cycle count, as reported by Bambu itself. This is the HLS
    # figure only. It is NOT the integrated latency the comparison needs; that
    # is measured by running the accelerator inside the CPU.
    if [ -f "$name/bambu_results_0.xml" ]; then
        cycles=$(grep -oE 'cycles[^0-9]*[0-9]+' "$name/bambu_results_0.xml" | head -1)
        echo "  standalone (HLS) ${cycles:-not reported}"
    fi
    echo
done

echo "=============================================================="
echo "Generated RTL to feed into the integrated measurement:"
for entry in "${CONFIGS[@]}"; do
    IFS='|' read -r name _ _ <<<"$entry"
    [ -f "$name/dot_product.v" ] && echo "  $name/dot_product.v"
done
echo
echo "Next: feasibility/stage_d/measure_integrated.sh runs each of these"
echo "inside the CPU and reports integrated cycles, which is the number the"
echo "2x latency-spread requirement is actually about."
exit $rc_total
