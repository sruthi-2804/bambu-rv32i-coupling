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
#
# This script writes only inside feasibility/stage_d/<config-name>/. It does not
# touch the verified V1 accelerator in feasibility/bambu_single_channel_test/,
# the Stage A RTL in feasibility/shared_memory/, or anything under src/, which
# it reads. Each configuration gets its own directory and the directory is
# cleared before use, so a re-run replaces that configuration and nothing else.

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

# --tb-param-size takes a BYTE size, so 8 ints is 32. It is required for pointer
# arguments, but it also disables Bambu's automated output verification, so the
# co-simulation PASS below comes from main_n.c's own return code and not from
# Bambu comparing against a reference. That is why verify_variants.sh re-checks
# every variant in our own testbenches rather than trusting this PASS.
SIM="--generate-tb=$TB --tb-param-size=a:32,b:32 --simulate --simulator=VERILATOR --no-clean"

# name|description|extra bambu flags
CONFIGS=(
  "c1_base|baseline, default scheduling and chaining|-O2 --clock-period=10"
  "c2_o0|low optimisation level|-O0 --clock-period=10"
  "c3_nochain|chaining disabled, loads and stores not chained|-O2 --clock-period=10 --no-chaining --do-not-chain-memories"
  "c4_serial|memory accesses serialised via virtual use-def chains|-O2 --clock-period=10 --serialize-memory-accesses"
  "c5_fastclk|tighter clock target with speculative SDC scheduling|-O3 --clock-period=5 --speculative-sdc-scheduling"
  # Extension configurations, added after c1-c5 measured only 1.55x at n=8 and
  # 1.63x at n=16. The aim is a legitimately slower schedule on the same kernel
  # and the same single 32-bit channel, by stacking the options that lengthen
  # the schedule rather than by adding delays.
  #
  # The reasoning: --serialize-memory-accesses alone did nothing at -O2, since
  # c4_serial is bit-identical to c1_base, but at -O0 the scheduler has far more
  # separate operations to order, so serialisation and disabled chaining should
  # compose rather than overlap. A tighter clock target then forces the
  # remaining chains apart into more stages.
  #
  # To beat 2x at n=16 a configuration needs 106 or more CPU-integrated cycles,
  # which is 100 or more accelerator cycles, against c2_o0's current 81.
  "c6_o0slow|-O0 with chaining disabled and memory accesses serialised|-O0 --clock-period=10 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
  "c7_o0tight|c6 plus a 2 ns clock target to force more pipeline stages|-O0 --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
  "c8_ostight|size-optimised, chaining disabled, 2 ns target|-Os --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
)

want=${1:-all}
rc_total=0

# ./generate_configs.sh print  shows the exact command lines without running
# them, so the documentation can quote this instead of a hand-copied list.
if [ "$want" = print ]; then
    for entry in "${CONFIGS[@]}"; do
        IFS='|' read -r name desc flags <<<"$entry"
        echo "# $name: $desc"
        echo "cd $HERE/$name && bambu $COMMON $flags $SIM $SRC"
        echo
    done
    exit 0
fi

for entry in "${CONFIGS[@]}"; do
    IFS='|' read -r name desc flags <<<"$entry"
    [ "$want" = all ] || [ "$want" = "$name" ] || continue

    echo "=============================================================="
    echo "$name: $desc"
    echo "  flags: $flags"
    echo "=============================================================="

    [ -n "$name" ] || { echo "empty config name, refusing to rm"; exit 1; }
    rm -rf "${HERE:?}/$name"
    mkdir -p "$HERE/$name"
    (
        cd "$HERE/$name" || exit 1
        # shellcheck disable=SC2086
        "$BAMBU" $COMMON $flags $SIM "$SRC" >bambu.log 2>&1
    )
    rc=$?

    tblog=$HERE/$name/HLS_output/simulation/testbench.log

    if [ $rc -ne 0 ]; then
        echo "  BAMBU FAILED (rc=$rc) -- see $name/bambu.log"
        [ -f "$tblog" ] && tail -20 "$tblog"
        rc_total=1
        continue
    fi

    if grep -q "^PASS" "$tblog" 2>/dev/null; then
        echo "  co-simulation PASS (main_n.c return code)"
    else
        echo "  co-simulation did NOT report PASS -- check $name/HLS_output/simulation/testbench.log"
        rc_total=1
    fi

    # Standalone cycle count, as reported by Bambu itself, from <CYCLES value="N"/>.
    # This is the HLS figure only. It is NOT the integrated latency the
    # comparison needs; that is measured by running the accelerator inside the CPU.
    if [ -f "$HERE/$name/bambu_results_0.xml" ]; then
        cycles=$(grep -oE '<CYCLES value="[0-9]+"' "$HERE/$name/bambu_results_0.xml" \
                 | grep -oE '[0-9]+' | head -1)
        echo "  standalone (HLS) cycles: ${cycles:-not reported}"
    fi

    # Catch an interface surprise now rather than during measurement. Captured
    # before printing: piping into sed would mask the exit status.
    iface=$("$HERE/check_interface.sh" "$HERE/$name/dot_product.v" 2>&1) || rc_total=1
    sed 's/^/  /' <<<"$iface"
    echo
done

echo "=============================================================="
echo "Generated RTL:"
for entry in "${CONFIGS[@]}"; do
    IFS='|' read -r name _ _ <<<"$entry"
    [ -f "$HERE/$name/dot_product.v" ] && echo "  $name/dot_product.v"
done
echo
echo "Next: ./verify_variants.sh checks each variant's interface, runs it at"
echo "several element counts over the shared memory, and measures how much read"
echo "latency it actually tolerates. Only verified variants go on to the"
echo "integrated measurement inside the CPU, which is the number the 2x"
echo "latency-spread requirement is actually about."
exit $rc_total
