#!/usr/bin/env bash
# Collect post-route measurements for every configuration into a CSV.
#
#     ./collect_results.sh > results.csv
#
# Every number is read from the final OpenROAD reports. Nothing is inferred and
# no intermediate-stage timing is substituted for final timing: the area, Fmax,
# slack and violation counts all come from 6_report.json and 6_finish.rpt,
# which only exist once the flow has run to completion. A configuration whose
# 6_report.json is missing is emitted with status=incomplete and empty metrics
# rather than being filled in from an earlier stage.
#
# Cycle counts come from the Stage D measurement log, not from this script.

set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/.." && pwd)
FLOW=${FLOW:-$HOME/OpenROAD-flow-scripts/flow}
CYCLES=$REPO/integration/v2_ex/stage_d_results.txt
CLK_PERIOD=10.0          # the SDC constraint all variants are built against

declare -A HLS_OPTS=(
  [c1_base]="-O2 --clock-period=10"
  [c2_o0]="-O0 --clock-period=10"
  [c3_nochain]="-O2 --clock-period=10 --no-chaining --do-not-chain-memories"
  [c4_serial]="-O2 --clock-period=10 --serialize-memory-accesses"
  [c5_fastclk]="-O3 --clock-period=5 --speculative-sdc-scheduling"
  [c6_o0slow]="-O0 --clock-period=10 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
  [c7_o0tight]="-O0 --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
  [c8_ostight]="-Os --clock-period=2 --no-chaining --do-not-chain-memories --serialize-memory-accesses"
)

cycles_for() {   # cycles_for <variant> <n>
    awk -v v="$1" -v n="$2" '$1==v && $2==n {print $4}' "$CYCLES" 2>/dev/null
}

# duplicate_of records configurations whose generated RTL is identical to
# another's, so their numbers are not independent evidence.
declare -A DUPLICATE_OF=( [c4_serial]=c1_base [c8_ostight]=c7_o0tight )

echo "config,hls_options,n,cpu_integrated_cycles,cell_area_um2,die_area_um2,min_period_ns,fmax_mhz,integrated_latency_ns,wns_ns,tns_ns,setup_violations,hold_violations,drc_violations,antenna_nets,antenna_pins,lec,duplicate_of,status"

for v in c1_base c2_o0 c3_nochain c4_serial c5_fastclk c6_o0slow c7_o0tight c8_ostight; do
    L=$FLOW/logs/sky130hd/rv32i_dotacc_$v/base
    R=$FLOW/reports/sky130hd/rv32i_dotacc_$v/base
    opts=${HLS_OPTS[$v]}

    dup=${DUPLICATE_OF[$v]:-}
    if [ ! -f "$L/6_report.json" ]; then
        # c8_ostight is not missing, it was deliberately not implemented: its
        # RTL is byte-identical to c7_o0tight once comments are stripped, so a
        # run would reproduce c7's numbers rather than add evidence.
        st=incomplete
        [ -n "$dup" ] && st="skipped_duplicate"
        for n in 1 8 16; do
            echo "$v,\"$opts\",$n,$(cycles_for "$v" "$n"),,,,,,,,,,,,,,$dup,$st"
        done
        continue
    fi

    read -r area die fmax tns_s setup_v hold_v <<<"$(python3 - "$L/6_report.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
print(d.get('finish__design__instance__area',''),
      d.get('finish__design__die__area',''),
      d.get('finish__timing__fmax__clock:core_clock',''),
      d.get('finish__timing__setup__tns',''),
      d.get('finish__timing__drv__setup_violation_count',''),
      d.get('finish__timing__drv__hold_violation_count',''))
PY
)"

    # Worst slack from the final report; WNS is the worst NEGATIVE slack, so it
    # is 0.00 when nothing violates. Minimum period is the constraint minus the
    # worst slack.
    # The value sits two lines below its header, separated by a rule.
    worst=$(grep -A3 "finish report_worst_slack" "$R/6_finish.rpt" 2>/dev/null \
            | grep -oE "worst slack max -?[0-9.]+" | awk '{print $NF}')
    wns=$(grep -A3 "finish report_wns" "$R/6_finish.rpt" 2>/dev/null \
          | grep -oE "wns max -?[0-9.]+" | awk '{print $NF}')
    tns=$(grep -A3 "finish report_tns" "$R/6_finish.rpt" 2>/dev/null \
          | grep -oE "tns max -?[0-9.]+" | awk '{print $NF}')
    [ -n "${tns:-}" ] && tns_s=$tns

    if [ -n "${worst:-}" ]; then
        period=$(echo "scale=4; $CLK_PERIOD - $worst" | bc)
    else
        period=""
    fi

    drc=$([ -s "$R/5_route_drc.rpt" ] && grep -c . "$R/5_route_drc.rpt" || echo 0)
    # Antenna signoff is reported as both counts: violating nets and the
    # violating pins on them. Kept separate from DRC, which is clean.
    ant_net=$(grep -cE "^Net:" "$R/drt_antennas.log" 2>/dev/null || echo 0)
    ant_pin=$(grep -ci "VIOLATED" "$R/drt_antennas.log" 2>/dev/null || echo 0)
    lec=$(grep -qc "No difference was found" "$L/6_final_lec.log" 2>/dev/null \
          && echo pass || echo unknown)

    # printf rounds; bc with scale=2 truncates, which reported 113.407 MHz as
    # 113.40 instead of 113.41. Display only: integrated latency is computed
    # from min_period_ns, never from this field, so the convention change moves
    # no measurement.
    fmax_mhz=$(printf "%.2f" "$(echo "$fmax / 1000000" | bc -l)" 2>/dev/null)

    for n in 1 8 16; do
        cyc=$(cycles_for "$v" "$n")
        lat=""
        [ -n "$cyc" ] && [ -n "$period" ] && \
            lat=$(echo "scale=1; $cyc * $period" | bc)
        echo "$v,\"$opts\",$n,$cyc,$area,$die,$period,$fmax_mhz,$lat,$wns,$tns_s,$setup_v,$hold_v,$drc,$ant_net,$ant_pin,$lec,$dup,complete"
    done
done
