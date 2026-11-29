#!/usr/bin/env bash
# Verilator-based regression driver for the RV32I core.
# Reads the ORIGINAL repository read-only; writes only inside compatibility_tests/.
# Mirrors run_all.sh's suite list and its ": ALL PASS" verdict rule.
set -u -o pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO:-$HERE/../references/rv32i_core}"
SIM="$REPO/riscv/riscv.srcs/sim_1/new"
SRCDIR="$REPO/riscv/riscv.srcs/sources_1/new"
CPU="$REPO/riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv"
SVA="$SIM/sva/riscv_cpu_sva.sv"
WORK="$HERE/verilator/regression"; LOGS="$HERE/logs/regression"
mkdir -p "$WORK" "$LOGS"
SRC=("$SRCDIR"/alu.sv "$SRCDIR"/branch.sv "$SRCDIR"/control_unit.sv "$SRCDIR"/data_memory.sv \
     "$SRCDIR"/immediate.sv "$SRCDIR"/instruction_memory.sv "$SRCDIR"/program_counter.sv \
     "$SRCDIR"/register_file.sv "$CPU")
UNIT=( "regression/tb_branch_unit_check.sv:tb_branch_unit_check"
       "regression/tb_control_unit_check.sv:tb_control_unit_check"
       "regression/tb_data_memory_subword_check.sv:tb_data_memory_subword_check" )
CPUS=( "regression/tb_cpu_alu_hazard_check.sv:tb_cpu_alu_hazard_check"
       "regression/tb_cpu_branch_check.sv:tb_cpu_branch_check"
       "regression/tb_cpu_jal_check.sv:tb_cpu_jal_check"
       "regression/tb_cpu_jalr_hazard_check.sv:tb_cpu_jalr_hazard_check"
       "regression/tb_cpu_loop_check.sv:tb_cpu_loop_check"
       "regression/tb_cpu_subword_utype_check.sv:tb_cpu_subword_utype_check"
       "perf/tb_perf_counter_check.sv:tb_perf_counter_check"
       "perf/tb_cpu_cpi_bench.sv:tb_cpu_cpi_bench" )
PASS=(); FAIL=()
run_suite() { # <tb> <top> <use_sva> [plusargs...]
  local tb="$1" top="$2" sva="$3"; shift 3
  local label="${top}${LABEL_SUFFIX:-}" files=("${SRC[@]}")
  [ "$sva" = 1 ] && files+=("$SVA")
  files+=("$SIM/$tb")
  printf '%-34s ' "$label"
  if verilator --binary --timing --assert -Wno-fatal -j "$(nproc)" \
       --top-module "$top" -Mdir "$WORK/obj_$label" "${files[@]}" \
       > "$LOGS/$label.build.log" 2>&1; then
    if timeout 900 "$WORK/obj_$label/V$top" "$@" > "$LOGS/$label.run.log" 2>&1; then
      if grep -q ': ALL PASS' "$LOGS/$label.run.log" && ! grep -q ': FAILED' "$LOGS/$label.run.log"
      then echo "PASS"; PASS+=("$label"); return 0; fi
      echo "FAIL (no ALL PASS banner)"
    else echo "FAIL (runtime/assertion; see logs/regression/$label.run.log)"; fi
  else echo "FAIL (build; see logs/regression/$label.build.log)"; fi
  FAIL+=("$label"); return 1
}
echo "=== RV32I regression under Verilator $(verilator --version | awk '{print $2}') ==="; echo
for e in "${UNIT[@]}"; do run_suite "${e%%:*}" "${e##*:}" 0; done
for e in "${CPUS[@]}"; do run_suite "${e%%:*}" "${e##*:}" 1; done
if [ "${1:-}" = "--random" ]; then
  echo; echo "--- random campaign (4 seeds) ---"
  for s in 20260919 1 12345 2718281828; do
    LABEL_SUFFIX=".seed$s" run_suite "random/tb_cpu_random_check.sv" tb_cpu_random_check 1 "+BASE_SEED=$s"
  done; unset LABEL_SUFFIX
  echo; grep -h 'aggregate CPI' "$LOGS"/tb_cpu_random_check.seed*.run.log 2>/dev/null
fi
echo; echo "=== summary ==="; echo "passed: ${#PASS[@]}"; echo "failed: ${#FAIL[@]}"
[ "${#FAIL[@]}" -ne 0 ] && { printf '  %s\n' "${FAIL[@]}"; exit 1; }
echo "All suites passed."
