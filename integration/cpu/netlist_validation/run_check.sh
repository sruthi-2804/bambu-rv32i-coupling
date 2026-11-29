#!/bin/bash
set -euo pipefail

# Repository root, derived from this script's location.
cd "$(dirname "${BASH_SOURCE[0]}")/../../.."

SRC=integration/cpu/accel_blocking_controller.sv
OUT=integration/cpu/netlist_validation

echo "Step 1: Synthesizing controller"

yosys -Q -T -l "$OUT/synthesis.log" -p "
    read_verilog -sv $SRC
    synth -top accel_blocking_controller -nofsm
    write_verilog -noattr $OUT/controller_netlist.v
"

echo "Step 2: Checking RTL against netlist"

yosys -Q -T -l "$OUT/equivalence.log" -p "
    read_verilog -sv $SRC
    proc
    opt
    rename accel_blocking_controller gold

    read_verilog $OUT/controller_netlist.v
    rename accel_blocking_controller gate
    proc
    opt
    proc
    opt

    equiv_make -blacklist $OUT/ignore_signals.txt gold gate equiv
    hierarchy -top equiv
    async2sync
    opt
    equiv_simple -seq 5
    equiv_induct -seq 20
    equiv_status -assert
"

echo "Controller equivalence PASS"
