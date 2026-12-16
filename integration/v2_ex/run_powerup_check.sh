#!/usr/bin/env bash
# Power-up check for the ASIC flow: is the integrated design correct when the
# accelerator's registers come up in an arbitrary state?
#
#     ./run_powerup_check.sh [variant]      # default c1_base
#
# Bambu's register_STD and register_SE primitives take a reset port and never
# reference it, so their power-up state comes only from an `=0` initialiser,
# which means nothing on real silicon. This builds a copy of the accelerator
# with those initialisers replaced, in three power-up scenarios, and checks that
# a DOTACC still returns 240 and that nothing was written to shared memory
# before the first launch.
#
# Icarus is used because it is four-state; Verilator folds the X away. The
# verified RTL is never modified: the copies are written to a scratch directory.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
SHARED=$REPO/feasibility/shared_memory
VARIANT=${1:-c1_base}
ACCEL=$REPO/feasibility/stage_d/$VARIANT/dot_product.v
WORK=$HERE/powerup_work

[ -f "$ACCEL" ] || { echo "no RTL for $VARIANT"; exit 1; }
rm -rf "$WORK"; mkdir -p "$WORK"

CORE=$(ls "$HERE"/rtl/*.sv | grep -v riscv_cpu_synth_top | tr '\n' ' ')
pass=0; fail=0

# Scenario names and what each does to the generated RTL.
#   xstate   every initialised register, including the FSM, comes up X
#   wrong    the FSM comes up in a valid but incorrect state
#   nores    as "wrong", and the FSM reset is removed as a control on the check
build_variant() {
    local mode=$1 out=$WORK/accel_$mode.v
    cp "$ACCEL" "$out"
    python3 - "$out" "$mode" <<'PY'
import sys
path, mode = sys.argv[1], sys.argv[2]
s = open(path).read()
s = s.replace("reg [BITSIZE_out1-1:0] reg_out1 =0;",
              "reg [BITSIZE_out1-1:0] reg_out1 = {BITSIZE_out1{1'bx}};")
s = s.replace("  reg reg_out1 =0;", "  reg reg_out1 = 1'bx;")
init = "22'bx" if mode == "xstate" else "S_18"
s = s.replace("reg [21:0] _present_state=S_0, _next_state;",
              "reg [21:0] _present_state = %s, _next_state;" % init)
if mode == "nores":
    s = s.replace("    if (reset == 1'b0) _present_state <= S_0;\n"
                  "    else _present_state <= _next_state;",
                  "    _present_state <= _next_state;")
open(path, 'w').write(s)
PY
    echo "$out"
}

echo "power-up check, accelerator $VARIANT"
for mode in xstate wrong nores; do
    accel=$(build_variant "$mode")
    printf '  %-8s ' "$mode"
    if ! iverilog -g2012 -s tb_powerup -o "$WORK/$mode.sim" \
            "$HERE/tb_powerup.sv" $CORE \
            "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" \
            "$accel" 2>"$WORK/$mode.build.log"; then
        echo "BUILD FAIL (see powerup_work/$mode.build.log)"
        fail=$((fail+1)); continue
    fi
    if vvp "$WORK/$mode.sim" >"$WORK/$mode.run.log" 2>&1; then
        echo "PASS  $(grep -oE 'x10 = -?[0-9]+' "$WORK/$mode.run.log"), stray writes $(grep -oE 'before first launch: [0-9]+' "$WORK/$mode.run.log" | awk '{print $NF}')"
        pass=$((pass+1))
    else
        echo "FAIL (see powerup_work/$mode.run.log)"
        grep -E "FAIL|\\\$fatal" "$WORK/$mode.run.log" | head -2 | sed 's/^/      /'
        fail=$((fail+1))
    fi
done

echo
echo "passed: $pass   failed: $fail"
# The "nores" scenario is informational: the FSM returns to idle long before the
# first DOTACC, so removing its reset does not break the result. It is reported
# rather than asserted, because it shows the check does not discriminate the
# reset itself.
[ "$fail" -eq 0 ] || exit 1
echo "Power-up check PASS"
