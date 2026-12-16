#!/usr/bin/env bash
# Stage D: integrated DOTACC latency for every accelerator variant.
#
#     ./run_stage_d.sh
#
# Measures two boundaries per run, both in CPU clock cycles:
#
#   accel        accel_start asserted -> accel_done asserted. The accelerator's
#                own execution over the shared memory.
#   issue_retire DOTACC first seen in EX -> its result written to rd, counted
#                inclusively. The whole instruction: blocking, drain, argument
#                fetch, execution and architectural writeback.
#
# The same program, CPU and memory interface are used for every variant; only
# the accelerator RTL and the element-count immediate change. The result is
# checked against the expected dot product on every run.
#
# Cycles are not nanoseconds. A latency comparison in ns needs the post-route
# clock period from Stage E, which is not available here, so this script
# deliberately reports cycles and ratios only.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SHARED=$REPO/feasibility/shared_memory
VARIANTS_DIR=$REPO/feasibility/stage_d
OUT=$HERE/stage_d_results.txt

COUNTS="1 8 16"
rc=0

{
    echo "# variant n accel_cycles issue_retire"
} >"$OUT"

printf '%-12s %4s %14s %14s %10s\n' variant n accel_cycles issue_retire result
for d in "$VARIANTS_DIR"/c*/; do
    [ -f "$d/dot_product.v" ] || continue
    name=$(basename "$d")
    for n in $COUNTS; do
        rm -rf "$HERE/obj_meas"
        if ! verilator --binary --timing --assert -Wno-fatal \
                -Mdir "$HERE/obj_meas" -o sim -GN="$n" \
                --top-module tb_dotacc_latency \
                "$HERE/tb_dotacc_latency.sv" "$HERE"/rtl/*.sv \
                "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" \
                "$d/dot_product.v" >"$HERE/obj_meas.build.log" 2>&1; then
            printf '%-12s %4s %s\n' "$name" "$n" "BUILD FAIL"
            rc=1; continue
        fi
        line=$("$HERE/obj_meas/sim" 2>&1 | grep MEASURE)
        if [ -z "$line" ]; then
            printf '%-12s %4s %s\n' "$name" "$n" "RUN FAIL"
            rc=1; continue
        fi
        a=$(sed -n 's/.*accel_cycles=\([0-9]*\).*/\1/p' <<<"$line")
        r=$(sed -n 's/.*issue_retire=\([0-9]*\).*/\1/p' <<<"$line")
        v=$(sed -n 's/.*result=\(-\?[0-9]*\).*/\1/p' <<<"$line")
        printf '%-12s %4s %14s %14s %10s\n' "$name" "$n" "$a" "$r" "$v"
        echo "$name $n $a $r" >>"$OUT"
    done
done

echo
echo "ratios per element count (max/min across variants)"
awk 'NR>1 {
        if (!(($2) in amin) || $3 < amin[$2]) amin[$2] = $3
        if (!(($2) in amax) || $3 > amax[$2]) amax[$2] = $3
        if (!(($2) in rmin) || $4 < rmin[$2]) rmin[$2] = $4
        if (!(($2) in rmax) || $4 > rmax[$2]) rmax[$2] = $4
     }
     END {
        printf "  %4s %22s %22s\n", "n", "accel max/min", "issue_retire max/min"
        for (n in amin)
            printf "  %4s %10d/%-4d = %-5.2f %10d/%-4d = %-5.2f\n",
                   n, amax[n], amin[n], amax[n]/amin[n],
                      rmax[n], rmin[n], rmax[n]/rmin[n]
     }' "$OUT" | sort -k2 -n

echo
echo "Cycle ratios only. The 2x requirement is stated in nanoseconds, which"
echo "needs the post-route clock period from Stage E; it is not answered here."
exit $rc
