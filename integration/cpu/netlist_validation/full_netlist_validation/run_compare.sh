#!/usr/bin/env bash
set -euo pipefail
ROOT="${1:-$(dirname "${BASH_SOURCE[0]}")/../../../..}"
ROOT="$(cd "$ROOT" && pwd)"
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"
python3 prepare.py "$ROOT"
mapfile -t SOURCES < sources.txt

echo '[1/5] Generate program image from original, verified testbench'
iverilog -g2012 -s tb_cpu_bambu -o program_sim \
    tb_dump_program.sv "$ROOT/integration/cpu/riscv_cpu/riscv_cpu.srcs/sources_1/new/riscv_cpu.sv" \
    "$ROOT/integration/cpu/riscv/riscv.srcs/sources_1/new/instruction_memory.sv" \
    "${SOURCES[@]}" > program_compile.log 2>&1
vvp program_sim > program_run.log 2>&1
grep -q 'CPU + BAMBU INTEGRATION: ALL PASS' program_run.log
[ -s program.hex ] || { echo 'Missing program.hex'; exit 1; }

echo '[2/5] Run instrumented RTL reference'
iverilog -g2012 -s tb_netlist_compare -o rtl_sim \
    tb_netlist_compare.sv riscv_cpu_observed.sv instruction_memory_program.sv \
    "${SOURCES[@]}" > rtl_compile.log 2>&1
vvp rtl_sim > rtl_run.log 2>&1
grep -q 'FULL DESIGN CHECK PASS' rtl_run.log
mv events.trace rtl_events.trace

echo '[3/5] Synthesize observed full CPU hierarchy with Yosys'
{
    echo "read_verilog -sv riscv_cpu_observed.sv instruction_memory_program.sv"
    printf 'read_verilog -sv '
    printf '%s ' "${SOURCES[@]}"
    printf '\n'
    echo 'synth -top riscv_cpu -nofsm'
    echo 'check -assert'
    echo 'write_verilog -noattr full_cpu_netlist.v'
} > synthesis.ys
yosys -Q -T -l synthesis.log -s synthesis.ys > synthesis_stdout.log 2>&1

SIMCELLS="$(yosys-config --datdir 2>/dev/null || true)/simcells.v"
if [ ! -f "$SIMCELLS" ]; then
    SIMCELLS=/usr/share/yosys/simcells.v
fi
[ -f "$SIMCELLS" ] || { echo "Could not locate Yosys simcells.v"; exit 1; }

echo '[4/5] Simulate full synthesized netlist'
iverilog -g2012 -s tb_netlist_compare -o gate_sim \
    tb_netlist_compare.sv full_cpu_netlist.v "$SIMCELLS" > gate_compile.log 2>&1
vvp gate_sim > gate_run.log 2>&1
grep -q 'FULL DESIGN CHECK PASS' gate_run.log
mv events.trace gate_events.trace

echo '[5/5] Compare exact event traces'
diff -u rtl_events.trace gate_events.trace > trace_diff.txt || {
    echo 'RTL and netlist transactions differ; inspect trace_diff.txt'
    exit 1
}
echo 'FULL CPU+BAMBU RTL/NETLIST TRACE COMPARISON PASS'
echo 'Results saved in:' "$DIR"
