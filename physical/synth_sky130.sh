#!/usr/bin/env bash
# Stage E pre-flight: map one complete V2 CPU + accelerator to Sky130HD cells
# with Yosys and report the mapped area and what the memories became.
#
#     ./synth_sky130.sh c1_base
#     ./synth_sky130.sh            # all five variants
#
# This is synthesis only. It answers what the design costs in standard cells and
# whether the arrays infer RAM or flip-flops. It does NOT give post-route area,
# WNS or Fmax; those need place-and-route, which needs an OpenROAD binary.
#
# The known Yosys failure mode on this repo is a silent empty netlist when the
# top is a wrapper whose hierarchical taps do not resolve, so the cell count is
# checked and a zero-cell result is treated as a failure rather than a pass.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
V2=$REPO/integration/v2_ex/rtl
SHARED=$REPO/feasibility/shared_memory
VARIANTS=$REPO/feasibility/stage_d
LIB=${LIB:-$HOME/OpenROAD-flow-scripts/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib}

[ -f "$LIB" ] || { echo "missing liberty: $LIB"; exit 1; }

# riscv_cpu_synth_top is deliberately excluded: it is a wrapper with
# hierarchical taps that Yosys cannot resolve, and including it is what
# produces the empty netlist.
CORE=$(ls "$V2"/*.sv | grep -v riscv_cpu_synth_top | tr '\n' ' ')

mkdir -p "$HERE/out"
rc=0

synth_one() {
    local name=$1
    local accel=$VARIANTS/$name/dot_product.v
    local ys=$HERE/out/$name.ys
    local log=$HERE/out/$name.log

    [ -f "$accel" ] || { echo "$name: missing $accel"; rc=1; return; }

    {
        echo "read_verilog -sv $CORE $SHARED/dual_port_data_memory.sv $SHARED/bambu_mem_adapter.sv"
        echo "read_verilog $accel"
        echo "hierarchy -check -top riscv_cpu"
        echo "synth -top riscv_cpu"
        echo "dfflibmap -liberty $LIB"
        echo "abc -liberty $LIB"
        echo "opt_clean"
        echo "tee -o $HERE/out/$name.stat.txt stat -liberty $LIB"
        echo "write_verilog $HERE/out/$name.netlist.v"
    } >"$ys"

    printf '%-12s ' "$name"
    if ! yosys -q -s "$ys" >"$log" 2>&1; then
        echo "YOSYS FAILED (see out/$name.log)"
        grep -iE "error" "$log" | head -3 | sed 's/^/    /'
        rc=1; return
    fi

    local cells area
    # The last "Chip area for module" line is riscv_cpu's own cells only; the
    # hierarchical total is the "top module" line.
    cells=$(grep -E "^ +Number of cells:" "$HERE/out/$name.stat.txt" | tail -1 | awk '{print $NF}')
    area=$(grep -E "Chip area for top module" "$HERE/out/$name.stat.txt" | awk '{print $NF}')
    local memarea
    memarea=$(grep -E "Chip area for module .*dual_port_data_memory" \
              "$HERE/out/$name.stat.txt" | awk '{print $NF}')

    if [ -z "${cells:-}" ] || [ "${cells:-0}" -eq 0 ] 2>/dev/null; then
        echo "EMPTY NETLIST -- zero cells, not a pass"
        rc=1; return
    fi

    echo "cells=${cells}  area=${area:-?} um^2"
}

want=${1:-all}
for d in "$VARIANTS"/c*/; do
    name=$(basename "$d")
    [ "$want" = all ] || [ "$want" = "$name" ] || continue
    synth_one "$name"
done

exit $rc
