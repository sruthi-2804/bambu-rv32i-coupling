#!/usr/bin/env bash
# Check that a generated accelerator has the interface the integration assumes:
# the V2 argument list (a, b, n) and exactly one 32-bit external memory channel.
#
# usage: check_interface.sh <dot_product.v>
#
# Reads the top-level port declarations only. Bambu emits them one per line
# between the module header and the signal declarations, so the region is cut
# out first rather than grepping the whole file, where the same names appear on
# submodule instances.

set -u

rtl=${1:?usage: check_interface.sh <dot_product.v>}
[ -f "$rtl" ] || { echo "  MISSING $rtl"; exit 1; }

# The submodules carry the same "Component and signal declarations" comment, so
# the terminator only counts once the top module header has been seen.
decl=$(awk '/^module dot_product\(/{f=1}
            f{print; if (/Component and signal declarations/) exit}' "$rtl")

if [ -z "$decl" ]; then
    echo "  FAIL no top-level module dot_product in $rtl"
    exit 1
fi

bad=0

want_port() {   # want_port <direction> <width-regex> <name> <width-description>
    local dir=$1 width=$2 name=$3 desc=$4
    local found
    if grep -qE "^[[:space:]]*$dir[[:space:]]+$width$name;" <<<"$decl"; then
        echo "  ok   $dir $desc $name"
        return
    fi
    found=$(grep -E "[[:space:]]$name;" <<<"$decl" | sed 's/^ *//;s/;$//' | tr '\n' ' ')
    if [ -n "$found" ]; then
        echo "  FAIL $name: want '$dir $desc', have '${found% }'"
    else
        echo "  FAIL $name: no such port on the top level"
    fi
    bad=1
}

W32='\[31:0\][[:space:]]*'

echo "interface: $rtl"
want_port input  "$W32" a                  "[31:0]"
want_port input  "$W32" b                  "[31:0]"
want_port input  "$W32" n                  "[31:0]"
want_port input  "$W32" M_Rdata_ram        "[31:0]"
want_port input  ""     M_DataRdy          "1-bit"
want_port output "$W32" Mout_addr_ram      "[31:0]"
want_port output "$W32" Mout_Wdata_ram     "[31:0]"
want_port output ""     Mout_oe_ram        "1-bit"
want_port output ""     Mout_we_ram        "1-bit"
want_port output '\[5:0\][[:space:]]*' Mout_data_ram_size "[5:0]"

# One channel only. MEM_ACC_NN / N1 would emit Mout_addr_ram_0, _1, ... so any
# suffixed memory port means the channel count changed.
if suffixed=$(grep -oE '\b(M_Rdata_ram|M_DataRdy|Mout_(oe|we|addr|Wdata)_ram|Mout_data_ram_size)_[0-9]+\b' <<<"$decl" | sort -u) \
   && [ -n "$suffixed" ]; then
    echo "  FAIL multiple memory channels: $(tr '\n' ' ' <<<"$suffixed")"
    bad=1
else
    echo "  ok   single external memory channel"
fi

[ $bad -eq 0 ] || exit 1
echo "  interface OK"
