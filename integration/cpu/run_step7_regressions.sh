#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
mkdir -p step7_results
CORE="riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv"
CONTROLLER="accel_blocking_controller.sv"
SPAD="../scratchpad/scratchpad.sv"
BAMBU="../../hls_out/dot_product.v"
SOURCES=( "$CONTROLLER" "$CORE" riscv/riscv.srcs/sources_1/new/*.sv "$SPAD" "$BAMBU" )
for exe in iverilog vvp; do command -v "$exe" >/dev/null || { echo "Missing $exe"; exit 1; }; done
for tb in tb_cpu_scratchpad tb_cpu_bambu tb_cpu_bambu_step6; do
  [[ -f "$tb.sv" ]] || { echo "Missing $tb.sv"; exit 1; }
  echo "===== $tb: compiling ====="
  iverilog -g2012 -s "$tb" -o "step7_results/$tb.sim" "$tb.sv" "${SOURCES[@]}" >"step7_results/$tb.compile.log" 2>&1 || {
    echo "COMPILE FAILED: $tb"; tail -40 "step7_results/$tb.compile.log"; exit 1;
  }
  echo "===== $tb: simulating ====="
  vvp "step7_results/$tb.sim" >"step7_results/$tb.run.log" 2>&1 || {
    echo "SIMULATION FAILED: $tb"; tail -60 "step7_results/$tb.run.log"; exit 1;
  }
  if ! grep -q 'ALL PASS' "step7_results/$tb.run.log"; then
    echo "NO ALL PASS MARKER: $tb"; tail -60 "step7_results/$tb.run.log"; exit 1
  fi
  grep -E 'ALL PASS|Checks:|Errors:|CPU cycles:|Accelerator launches:|Accelerator commits:' "step7_results/$tb.run.log" || true
  echo
 done
 echo 'STEP 7A REGRESSION: ALL 3 TESTBENCHES PASS'
 echo 'Logs: integration/cpu/step7_results/'
