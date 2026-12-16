#!/usr/bin/env bash
# Verify each generated Stage D variant before it is trusted for measurement.
#
#     ./verify_variants.sh              # every variant that exists
#     ./verify_variants.sh c3_nochain   # one
#
# For each variant:
#   1. top-level interface is (a, b, n) over one 32-bit memory channel
#   2. it computes the right answer at several element counts, reading operands
#      that reached the shared memory only through CPU stores on port A
#   3. the same at a translated address base
#   4. how much read latency it actually tolerates, measured by sweeping, not
#      assumed from the V1 result
#
# Check 4 is the one that must not be skipped. A statically scheduled datapath
# ignores M_DataRdy, so a variant whose schedule assumes a different memory
# latency will return a wrong answer silently: no hang, no error flag. If any
# variant turns out not to accept exactly 1 cycle, the adapter cannot drive it
# unchanged and the integration has to be revisited for that variant.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SHARED=$HERE/../shared_memory
VFLAGS="--binary --timing --assert -Wno-fatal"

# Element counts. 8 is the anchor that must reproduce 240; 1 and 2 catch loop
# prologue and epilogue bugs; 9 and 16 run past the point where b goes negative,
# which no fixed-length accelerator can accidentally get right.
COUNTS="1 2 3 7 8 9 16"
ADAPTER_LATENCY=1          # what dual_port_data_memory actually provides
MAX_LAT=8

pass=0
fail=0
log() { printf '  %-44s %s\n' "$1" "$2"; }

build() {   # build <objdir> <top> <sources...>
    local dir=$1 top=$2; shift 2
    rm -rf "$HERE/$dir"
    verilator $VFLAGS -Mdir "$HERE/$dir" -o sim --top-module "$top" "$@" \
        >"$HERE/$dir.build.log" 2>&1
}

# Sweep the injected read latency and echo the list of values this RTL accepts.
# Echoes nothing if the build failed; the caller distinguishes that by rc.
sweep_latency() {   # sweep_latency <objtag> <wrap.sv> <rtl>
    local tag=$1 wrap=$2 rtl=$3 tolerated=""
    build "$tag" tb_variant_latency -GN=8 \
        "$HERE/tb_variant_latency.sv" "$wrap" "$rtl" || return 1
    for l in $(seq 1 $MAX_LAT); do
        if "$HERE/$tag/sim" "+latency=$l" >"$HERE/$tag.$l.run.log" 2>&1; then
            tolerated="$tolerated $l"
        fi
    done
    echo "${tolerated# }"
}

# Report a measured latency set against what the shared memory actually gives.
judge_latency() {   # judge_latency <tolerated-list>
    local tolerated=$1
    log "read latencies tolerated" "[${tolerated:-none}]"
    if [ "$tolerated" = "$ADAPTER_LATENCY" ]; then
        log "latency contract" "PASS (exactly $ADAPTER_LATENCY cycle, as the adapter provides)"
        pass=$((pass+1))
    elif [[ " $tolerated " == *" $ADAPTER_LATENCY "* ]]; then
        log "latency contract" "PASS but WIDER than expected: [$tolerated]"
        echo "      Tolerates more than $ADAPTER_LATENCY cycle. The adapter still drives it"
        echo "      correctly, but the fixed-latency claim is variant-specific and the"
        echo "      report must say so."
        pass=$((pass+1))
    else
        log "latency contract" "FAIL -- does NOT accept $ADAPTER_LATENCY cycle"
        echo "      The shared memory gives $ADAPTER_LATENCY-cycle reads. This variant needs"
        echo "      [${tolerated:-none}], so bambu_mem_adapter cannot drive it unchanged."
        echo "      Do not measure this variant until the mismatch is resolved."
        fail=$((fail+1))
    fi
}

verify_one() {
    local name=$1
    local rtl=$HERE/$name/dot_product.v
    local summary_cycles="-"

    echo "=============================================================="
    echo "$name"
    echo "=============================================================="

    if [ ! -f "$rtl" ]; then
        log "generated RTL present" "MISSING ($name/dot_product.v)"
        fail=$((fail+1))
        return
    fi

    # Capture before printing: piping into sed would mask the exit status.
    local iface_out iface_rc
    iface_out=$("$HERE/check_interface.sh" "$rtl" 2>&1)
    iface_rc=$?
    sed 's/^/  /' <<<"$iface_out"
    if [ $iface_rc -ne 0 ]; then
        log "interface" "FAIL -- not simulating a variant with the wrong interface"
        fail=$((fail+1))
        return
    fi
    pass=$((pass+1))

    # --- functional, through the shared memory -----------------------------
    for n in $COUNTS; do
        if ! build "obj_${name}_n$n" tb_variant_shared_memory \
                -GN="$n" \
                "$HERE/tb_variant_shared_memory.sv" "$HERE/accel_wrap_v2.sv" \
                "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" \
                "$rtl"; then
            log "n=$n build" "BUILD FAIL (see obj_${name}_n$n.build.log)"
            fail=$((fail+1)); continue
        fi
        "$HERE/obj_${name}_n$n/sim" >"$HERE/obj_${name}_n$n.run.log" 2>&1
        if [ $? -eq 0 ]; then
            local got
            got=$(grep -oE 'result=-?[0-9]+ cycles=[0-9]+' "$HERE/obj_${name}_n$n.run.log")
            log "n=$n through shared memory" "PASS  ${got}"
            [ "$n" = 8 ] && summary_cycles=$(grep -oE 'cycles=[0-9]+' \
                "$HERE/obj_${name}_n$n.run.log" | head -1 | cut -d= -f2)
            pass=$((pass+1))
        else
            log "n=$n through shared memory" "FAIL (see obj_${name}_n$n.run.log)"
            grep -E '^FAIL|%Fatal' "$HERE/obj_${name}_n$n.run.log" | head -3 | sed 's/^/      /'
            fail=$((fail+1))
        fi
    done

    # --- address translation ----------------------------------------------
    if build "obj_${name}_base" tb_variant_shared_memory \
            -GN=8 -GACCEL_BASE=1073741824 \
            "$HERE/tb_variant_shared_memory.sv" "$HERE/accel_wrap_v2.sv" \
            "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" \
            "$rtl" \
       && "$HERE/obj_${name}_base/sim" >"$HERE/obj_${name}_base.run.log" 2>&1; then
        log "n=8 at base 0x40000000" "PASS"
        pass=$((pass+1))
    else
        log "n=8 at base 0x40000000" "FAIL (see obj_${name}_base.run.log)"
        fail=$((fail+1))
    fi

    # --- actual read-latency tolerance -------------------------------------
    local tolerated
    if tolerated=$(sweep_latency "obj_${name}_lat" "$HERE/accel_wrap_v2.sv" "$rtl"); then
        judge_latency "$tolerated"
    else
        log "latency sweep build" "BUILD FAIL (see obj_${name}_lat.build.log)"
        fail=$((fail+1))
    fi

    echo
    printf '  %-20s n=8 integrated-with-memory cycles: %s\n' "$name" "$summary_cycles"
    echo "  (accelerator plus shared memory only; the CPU-side argument-block"
    echo "   fetch and pipeline drain are added in Stage B measurement)"
    echo
}

# Prove the harness itself works, using the verified V1 accelerator. V1 has no n
# port and is fixed at 8 elements, so this cannot replace variant verification;
# it only establishes that the testbenches, the wrapper and this script report
# correctly against real generated RTL. Runnable before any V2 RTL exists.
selftest() {
    local v1=$HERE/../bambu_single_channel_test/dot_product.v
    local wrap=$HERE/accel_wrap_v1.sv

    echo "=============================================================="
    echo "harness self-test against the verified V1 accelerator"
    echo "  (not a Stage D variant: V1 is fixed at 8 elements)"
    echo "=============================================================="

    [ -f "$v1" ] || { log "V1 RTL present" "MISSING $v1"; fail=$((fail+1)); return; }

    if build obj_selftest_n8 tb_variant_shared_memory -GN=8 \
            "$HERE/tb_variant_shared_memory.sv" "$wrap" \
            "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" "$v1" \
       && "$HERE/obj_selftest_n8/sim" >"$HERE/obj_selftest_n8.run.log" 2>&1; then
        log "n=8 must give 240" "PASS  $(grep -oE 'result=-?[0-9]+ cycles=[0-9]+' \
            "$HERE/obj_selftest_n8.run.log")"
        pass=$((pass+1))
    else
        log "n=8 must give 240" "FAIL (see obj_selftest_n8.run.log)"
        fail=$((fail+1))
    fi

    # Negative control: the harness must not quietly pass at an element count
    # the V1 accelerator cannot honour.
    if build obj_selftest_n4 tb_variant_shared_memory -GN=4 \
            "$HERE/tb_variant_shared_memory.sv" "$wrap" \
            "$SHARED/dual_port_data_memory.sv" "$SHARED/bambu_mem_adapter.sv" "$v1" \
       && "$HERE/obj_selftest_n4/sim" >"$HERE/obj_selftest_n4.run.log" 2>&1; then
        log "n=4 must be rejected" "FAIL -- harness accepted a wrong element count"
        fail=$((fail+1))
    else
        log "n=4 must be rejected" "PASS (rejected as required)"
        pass=$((pass+1))
    fi

    local tolerated
    if tolerated=$(sweep_latency obj_selftest_lat "$wrap" "$v1"); then
        judge_latency "$tolerated"
    else
        log "latency sweep build" "BUILD FAIL"
        fail=$((fail+1))
    fi
    echo
}

want=${1:-all}

if [ "$want" = selftest ]; then
    selftest
    echo "=============================================================="
    echo "checks passed: $pass   failed: $fail"
    [ "$fail" -eq 0 ] || { echo "HARNESS SELF-TEST FAILED"; exit 1; }
    echo "HARNESS SELF-TEST PASS"
    exit 0
fi

found=0
for d in "$HERE"/c*/; do
    [ -d "$d" ] || continue
    name=$(basename "$d")
    [ "$want" = all ] || [ "$want" = "$name" ] || continue
    found=1
    verify_one "$name"
done

if [ $found -eq 0 ]; then
    echo "No generated variants found in $HERE."
    echo "Run ./generate_configs.sh first (Bambu must be launched by hand)."
    exit 1
fi

echo "=============================================================="
echo "checks passed: $pass   failed: $fail"
[ "$fail" -eq 0 ] || { echo "VARIANT VERIFICATION FAILED"; exit 1; }
echo "ALL VARIANTS VERIFIED"
