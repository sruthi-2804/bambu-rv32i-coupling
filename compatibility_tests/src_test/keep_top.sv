// Yosys-compatibility experiment ONLY. Not part of the original repository.
module riscv_cpu_yosys_top (input logic clk, input logic reset);
    (* keep *) riscv_cpu u_cpu (.clk(clk), .reset(reset));
endmodule
