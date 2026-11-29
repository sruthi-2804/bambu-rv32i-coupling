`timescale 1ns / 1ps
// AREA COST PROBE ONLY - not an implementation.
// 16x32 scratchpad with 1 write port and 2 registered read ports.
module scratch_probe (
    input  logic        clk,
    input  logic        we, input logic [3:0] waddr, input logic [31:0] wdata,
    input  logic [3:0]  raddr0, raddr1,
    input  logic        oe0, oe1,
    output logic [31:0] rdata0, rdata1
);
    logic [31:0] spm [0:15];
    always_ff @(posedge clk) if (we) spm[waddr] <= wdata;
    always_ff @(posedge clk) begin
        rdata0 <= oe0 ? spm[raddr0] : 32'b0;
        rdata1 <= oe1 ? spm[raddr1] : 32'b0;
    end
endmodule
