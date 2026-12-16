#!/usr/bin/env bash
# Install the V2 design into the existing OpenROAD-flow-scripts tree.
#
#     ./install.sh              # all five variants
#     ./install.sh c1_base      # one
#
# Copies the RTL into ORFS's own src/ directory rather than pointing at this
# repository, because the flow runs inside a container where only the ORFS tree
# is mounted. The copy is refreshed on every run and this repository stays the
# authoritative source, so the two cannot drift.
#
# Every variant gets the same config template, SDC, platform and utilisation.
# The only thing that differs is which dot_product.v is copied in.

set -eu

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
ORFS=${ORFS:-$HOME/OpenROAD-flow-scripts}
DESIGNS=$ORFS/flow/designs

[ -d "$DESIGNS" ] || { echo "ORFS designs dir not found: $DESIGNS"; exit 1; }

V2=$REPO/integration/v2_ex/rtl
SHARED=$REPO/feasibility/shared_memory
VARIANTS=$REPO/feasibility/stage_d

install_one() {
    local v=$1
    local nick=rv32i_dotacc_$v
    local src=$DESIGNS/src/$nick
    local cfg=$DESIGNS/sky130hd/$nick

    [ -f "$VARIANTS/$v/dot_product.v" ] || { echo "no RTL for $v"; return 1; }

    rm -rf "$src" "$cfg"
    mkdir -p "$src" "$cfg"

    # Two files are deliberately left out. riscv_cpu_synth_top taps signals
    # hierarchically from the parent, which Yosys cannot resolve; the core
    # carries real observability output ports instead, which is what keeps the
    # netlist from being empty. data_memory is the V1 single-port memory,
    # replaced here by dual_port_data_memory, and shipping it would misrepresent
    # what the ASIC source list contains.
    for f in "$V2"/*.sv; do
        case "$f" in
            *riscv_cpu_synth_top.sv|*/data_memory.sv) continue;;
        esac
        cp "$f" "$src/"
    done
    cp "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" "$src/"
    cp "$VARIANTS/$v/dot_product.v" "$src/"

    sed "s/@VARIANT@/$v/g" "$HERE/config.mk.in" >"$cfg/config.mk"
    cp "$HERE/constraint.sdc" "$cfg/constraint.sdc"

    echo "  $nick  ($(ls "$src" | wc -l) source files)"
}

want=${1:-all}
echo "installing into $DESIGNS"
for d in "$VARIANTS"/c*/; do
    v=$(basename "$d")
    [ "$want" = all ] || [ "$want" = "$v" ] || continue
    install_one "$v"
done

cat <<'EOF'

Run one variant (from the ORFS flow directory, inside the container):

  cd ~/OpenROAD-flow-scripts
  docker run --rm -it -v $PWD:/OpenROAD-flow-scripts -w /OpenROAD-flow-scripts/flow \
    openroad/orfs:latest \
    bash -c 'source ../env.sh && make DESIGN_CONFIG=./designs/sky130hd/rv32i_dotacc_c1_base/config.mk'

Then read the result:

  make DESIGN_CONFIG=./designs/sky130hd/rv32i_dotacc_c1_base/config.mk finish
  cat logs/sky130hd/rv32i_dotacc_c1_base/base/6_report.log
EOF
