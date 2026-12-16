#!/usr/bin/env bash
# Stage A regression: the shared data memory, the Bambu memory adapter, and the
# real generated single-channel accelerator reading CPU-written operands.
#
# Exits non-zero if any check fails. Run from this directory.

set -u

ACCEL_RTL=../bambu_single_channel_test/dot_product.v
VFLAGS="--binary --timing --assert -Wno-fatal"
pass=0
fail=0

log() { printf '%-52s %s\n' "$1" "$2"; }

build() {
    local dir=$1 top=$2; shift 2
    rm -rf "$dir"
    verilator $VFLAGS -Mdir "$dir" -o sim --top-module "$top" "$@" \
        >"$dir.build.log" 2>&1
}

# run <name> <dir> <top> <expect pass|fail> <plusargs> -- <sources...>
run_case() {
    local name=$1 dir=$2 top=$3 expect=$4 plusargs=$5; shift 6
    if ! build "$dir" "$top" "$@"; then
        log "$name" "BUILD FAIL (see $dir.build.log)"
        fail=$((fail+1)); return
    fi
    # shellcheck disable=SC2086
    "./$dir/sim" $plusargs >"$dir.run.log" 2>&1
    local rc=$?
    if [ "$expect" = pass ] && [ $rc -eq 0 ]; then
        log "$name" "PASS"; pass=$((pass+1))
    elif [ "$expect" = fail ] && [ $rc -ne 0 ]; then
        log "$name" "PASS (failed as required)"; pass=$((pass+1))
    else
        log "$name" "FAIL (rc=$rc, expected $expect; see $dir.run.log)"
        fail=$((fail+1))
    fi
}

echo "=== memory and adapter ==="
run_case "dual-port smoke test" obj_smoke tb_dual_port_memory pass "" -- \
    tb_dual_port_memory.sv dual_port_data_memory.sv
run_case "memory + adapter directed tests" obj_unit tb_shared_memory pass "" -- \
    tb_shared_memory.sv dual_port_data_memory.sv bambu_mem_adapter.sv

echo
echo "=== real accelerator over shared memory ==="
run_case "CPU writes operands, accel reads (base 0)" obj_e2e \
    tb_accel_shared_memory pass "" -- \
    tb_accel_shared_memory.sv dual_port_data_memory.sv bambu_mem_adapter.sv "$ACCEL_RTL"

# Same test with a translated address space, to prove the adapter retargets
# Bambu's address range onto the CPU's low data memory.
rm -rf obj_e2e_base
if verilator $VFLAGS -Mdir obj_e2e_base -o sim -GACCEL_BASE=1073741824 \
        --top-module tb_accel_shared_memory \
        tb_accel_shared_memory.sv dual_port_data_memory.sv bambu_mem_adapter.sv \
        "$ACCEL_RTL" >obj_e2e_base.build.log 2>&1 \
   && ./obj_e2e_base/sim >obj_e2e_base.run.log 2>&1; then
    log "same test, base 0x40000000" "PASS"; pass=$((pass+1))
else
    log "same test, base 0x40000000" "FAIL (see obj_e2e_base.run.log)"
    fail=$((fail+1))
fi

echo
echo "=== protocol characterisation ==="
run_case "protocol trace against reference model" obj_proto \
    tb_bambu_protocol_trace pass "" -- \
    tb_bambu_protocol_trace.sv "$ACCEL_RTL"

# The accelerator ignores M_DataRdy and is statically scheduled, so exactly one
# cycle of read latency is correct and anything else silently corrupts the
# result. Both halves are asserted: latency 1 must pass, latency 2 must not.
# If a future Bambu configuration ever makes latency 2 pass, this guard fires
# and the fixed-latency requirement needs revisiting.
build obj_lat tb_bambu_latency_tolerance \
    tb_bambu_latency_tolerance.sv "$ACCEL_RTL"
for spec in "1 pass" "2 fail" "4 fail"; do
    set -- $spec
    lat=$1 expect=$2
    ./obj_lat/sim "+latency=$lat" >"obj_lat.$lat.run.log" 2>&1
    rc=$?
    if { [ "$expect" = pass ] && [ $rc -eq 0 ]; } || \
       { [ "$expect" = fail ] && [ $rc -ne 0 ]; }; then
        log "port B latency $lat must $expect" "PASS"; pass=$((pass+1))
    else
        log "port B latency $lat must $expect" "FAIL (rc=$rc)"; fail=$((fail+1))
    fi
done

echo
echo "-------------------------------------"
echo "passed: $pass   failed: $fail"
[ "$fail" -eq 0 ] || exit 1
echo "Stage A regression PASS"
