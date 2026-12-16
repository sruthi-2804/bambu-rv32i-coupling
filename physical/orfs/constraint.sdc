# Timing constraints for the V2 RV32I + Bambu DOTACC design.
#
# 10 ns is the clock period four of the five variants were generated for
# (--clock-period=10); c5_fastclk was generated for 5 ns. The same 10 ns is
# applied to every variant anyway, because the comparison requires identical
# constraints and the CPU and accelerator share one clock. Constraining at the
# HLS target also tests directly whether the integrated design meets the
# assumption the HLS scheduler was given.
#
# Same structure as the sky130hd/riscv32i and ibex reference constraints: a real
# clock on the port plus a virtual clock for I/O, and 20 percent of the period
# budgeted to input and output delay. The clock latency matches the riscv32i
# reference for this platform.

current_design riscv_cpu

set clk_name    core_clock
set clk_port_name clk
set clk_period  10.0
set clk_io_pct  0.2

set clk_port [get_ports $clk_port_name]

create_clock -name $clk_name -period $clk_period $clk_port

set clk_io_name vclk_$clk_name
create_clock -name $clk_io_name -period $clk_period

set_clock_latency 0.775 [get_clocks $clk_name]
set_clock_latency 0.775 [get_clocks $clk_io_name]

set non_clock_inputs [all_inputs -no_clocks]

set_input_delay  [expr { $clk_period * $clk_io_pct }] -clock $clk_io_name $non_clock_inputs
set_output_delay [expr { $clk_period * $clk_io_pct }] -clock $clk_io_name [all_outputs]
