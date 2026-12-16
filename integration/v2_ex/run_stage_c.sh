#!/usr/bin/env bash
# Stage C: the RV32I regression suites run against the actual V2 core.
#
#     ./run_stage_c.sh            # all suites
#     ./run_stage_c.sh --random   # include the 4-seed random campaign
#
# Mirrors compatibility_tests/run_verilator_regression.sh, but substitutes the
# V2 core, the shared dual-port memory, the adapter and a generated accelerator
# for the V1 reference core. The testbenches themselves are read unmodified from
# references/rv32i_core; only the RTL under test changes.
#
# Coverage accounting matters here. tb_data_memory_subword_check instantiates
# the V1 data_memory module directly, which the V2 core does not use, so it is
# NOT counted as V2 coverage; the Stage A directed test of the shared memory and
# adapter is run in its place. tb_branch_unit_check and tb_control_unit_check
# exercise branch.sv and control_unit.sv, which V2 uses unchanged, so they are
# run against the V2 copies and counted.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
REF=$REPO/references/rv32i_core
SIM=$REF/riscv/riscv.srcs/sim_1/new
SVA=$SIM/sva/riscv_cpu_sva.sv
SHARED=$REPO/feasibility/shared_memory
ACCEL=${ACCEL:-$REPO/feasibility/stage_d/c1_base/dot_product.v}

WORK=$HERE/stage_c; LOGS=$HERE/stage_c/logs
mkdir -p "$WORK" "$LOGS"

V2_SRC=("$HERE"/rtl/*.sv "$SHARED/dual_port_data_memory.sv" \
        "$SHARED/bambu_mem_adapter.sv" "$ACCEL")

VFLAGS="--binary --timing --assert -Wno-fatal"

PASS=(); FAIL=()

run_suite() {   # run_suite <tb-relative-path> <top> <use_sva> [plusargs...]
    local tb=$1 top=$2 sva=$3; shift 3
    local label="${top}${LABEL_SUFFIX:-}"
    local files=("${V2_SRC[@]}")
    [ "$sva" = 1 ] && files+=("$SVA")
    files+=("$SIM/$tb")
    printf '%-38s ' "$label"
    if verilator $VFLAGS -j "$(nproc)" --top-module "$top" \
            -Mdir "$WORK/obj_$label" "${files[@]}" \
            >"$LOGS/$label.build.log" 2>&1; then
        if timeout 900 "$WORK/obj_$label/V$top" "$@" >"$LOGS/$label.run.log" 2>&1; then
            if grep -q ': ALL PASS' "$LOGS/$label.run.log" \
               && ! grep -q ': FAILED' "$LOGS/$label.run.log"; then
                echo "PASS"; PASS+=("$label"); return 0
            fi
            echo "FAIL (no ALL PASS banner)"
        else
            echo "FAIL (runtime/assertion; see stage_c/logs/$label.run.log)"
        fi
    else
        echo "FAIL (build; see stage_c/logs/$label.build.log)"
    fi
    FAIL+=("$label"); return 1
}

echo "=== V2 core under Verilator $(verilator --version | awk '{print $2}') ==="
echo "accelerator: ${ACCEL#$REPO/}"
echo

echo "--- module suites (modules V2 uses unchanged) ---"
run_suite regression/tb_branch_unit_check.sv  tb_branch_unit_check  0
run_suite regression/tb_control_unit_check.sv tb_control_unit_check 0

echo
echo "--- shared memory, replacing the V1 data_memory unit test ---"
printf '%-38s ' "tb_shared_memory"
rm -rf "$WORK/obj_tb_shared_memory"
if verilator $VFLAGS -Mdir "$WORK/obj_tb_shared_memory" -o sim \
        --top-module tb_shared_memory \
        "$SHARED/tb_shared_memory.sv" "$SHARED/dual_port_data_memory.sv" \
        "$SHARED/bambu_mem_adapter.sv" >"$LOGS/tb_shared_memory.build.log" 2>&1 \
   && "$WORK/obj_tb_shared_memory/sim" >"$LOGS/tb_shared_memory.run.log" 2>&1; then
    echo "PASS"; PASS+=("tb_shared_memory")
else
    echo "FAIL (see stage_c/logs/tb_shared_memory.run.log)"; FAIL+=("tb_shared_memory")
fi

echo
echo "--- full CPU suites against the V2 core ---"
run_suite regression/tb_cpu_alu_hazard_check.sv   tb_cpu_alu_hazard_check   1
run_suite regression/tb_cpu_branch_check.sv       tb_cpu_branch_check       1
run_suite regression/tb_cpu_jal_check.sv          tb_cpu_jal_check          1
run_suite regression/tb_cpu_jalr_hazard_check.sv  tb_cpu_jalr_hazard_check  1
run_suite regression/tb_cpu_loop_check.sv         tb_cpu_loop_check         1
run_suite regression/tb_cpu_subword_utype_check.sv tb_cpu_subword_utype_check 1
run_suite perf/tb_perf_counter_check.sv           tb_perf_counter_check     1
run_suite perf/tb_cpu_cpi_bench.sv                tb_cpu_cpi_bench          1

if [ "${1:-}" = "--random" ]; then
    echo
    echo "--- random campaign (4 seeds) ---"
    # The random suite runs hundreds of programs in one simulation and compares
    # against a reference model whose memory is cleared per program. The shared
    # memory has no reset clear by design, so this suite alone is built with the
    # simulation-only clear enabled. Nothing else uses it and it is invisible to
    # synthesis.
    VFLAGS="$VFLAGS +define+DMEM_SIM_CLEAR_ON_RESET"
    for s in 20260919 1 12345 2718281828; do
        LABEL_SUFFIX=".seed$s" run_suite random/tb_cpu_random_check.sv \
            tb_cpu_random_check 1 "+BASE_SEED=$s"
    done
    unset LABEL_SUFFIX
    echo
    grep -h 'aggregate CPI' "$LOGS"/tb_cpu_random_check.seed*.run.log 2>/dev/null
fi

echo
echo "=== summary ==="
echo "passed: ${#PASS[@]}"
echo "failed: ${#FAIL[@]}"
if [ "${#FAIL[@]}" -ne 0 ]; then
    printf '  %s\n' "${FAIL[@]}"
    exit 1
fi
echo "All V2 suites passed."
