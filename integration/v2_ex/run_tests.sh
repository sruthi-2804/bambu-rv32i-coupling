#!/usr/bin/env bash
# Stage B regression for the EX-stage DOTACC integration.
#
#     ./run_tests.sh            # controller unit test + all five variants
#     ./run_tests.sh c3_nochain # one variant
#
# The accelerator RTL comes from feasibility/stage_d/<variant>/dot_product.v and
# is read, never modified. The shared memory and adapter are used directly from
# feasibility/shared_memory/ so there is only one copy of the verified Stage A
# RTL and it cannot drift from what was characterised there.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SHARED=$HERE/../../feasibility/shared_memory
VARIANTS_DIR=$HERE/../../feasibility/stage_d
VFLAGS="--binary --timing --assert -Wno-fatal"

CORE=("$HERE"/rtl/*.sv)
MEM=("$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv")

pass=0
fail=0
log() { printf '%-44s %s\n' "$1" "$2"; }

run_tb() {   # run_tb <label> <objdir> <top> <sources...>
    local label=$1 dir=$2 top=$3; shift 3
    rm -rf "$HERE/$dir"
    if ! verilator $VFLAGS -Mdir "$HERE/$dir" -o sim --top-module "$top" "$@" \
            >"$HERE/$dir.build.log" 2>&1; then
        log "$label" "BUILD FAIL (see $dir.build.log)"
        fail=$((fail+1)); return
    fi
    if "$HERE/$dir/sim" >"$HERE/$dir.run.log" 2>&1; then
        log "$label" "PASS  $(grep -oE 'checks: [0-9]+' "$HERE/$dir.run.log" | head -1)"
        pass=$((pass+1))
    else
        log "$label" "FAIL (see $dir.run.log)"
        grep -E '^FAIL|%Fatal' "$HERE/$dir.run.log" | head -5 | sed 's/^/    /'
        fail=$((fail+1))
    fi
}

echo "=== controller unit test ==="
run_tb "accel_ex_controller" obj_ctrl tb_accel_ex_controller \
    "$HERE/tb_accel_ex_controller.sv" "$HERE/rtl/accel_ex_controller.sv"

echo
echo "=== full CPU integration, per accelerator variant ==="
want=${1:-all}
for d in "$VARIANTS_DIR"/c*/; do
    [ -f "$d/dot_product.v" ] || continue
    name=$(basename "$d")
    [ "$want" = all ] || [ "$want" = "$name" ] || continue
    run_tb "DOTACC in EX with $name" "obj_$name" tb_cpu_dotacc \
        "$HERE/tb_cpu_dotacc.sv" "${CORE[@]}" "${MEM[@]}" "$d/dot_product.v"
done

echo
echo "-------------------------------------"
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ] || exit 1
echo "Stage B regression PASS"
