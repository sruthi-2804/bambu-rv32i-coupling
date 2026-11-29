#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
iverilog -g2012 -s tb_cpu_bambu_timing -o cpu_bambu_timing_sim \
  tb_cpu_bambu_timing.sv accel_blocking_controller.sv \
  riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv \
  riscv/riscv.srcs/sources_1/new/*.sv \
  ../scratchpad/scratchpad.sv ../../hls_out/dot_product.v
vvp cpu_bambu_timing_sim | tee dotacc_timing.log
