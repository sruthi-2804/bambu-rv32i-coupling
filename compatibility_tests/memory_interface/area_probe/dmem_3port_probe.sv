`timescale 1ns / 1ps
// AREA COST PROBE - not an implementation, not instantiated anywhere.
// Same 256x32 array as data_memory.sv, plus two extra registered read ports.
module dmem_3port_probe (
    input  logic        clk, reset, mem_read, mem_write,
    input  logic [31:0] address, write_data,
    input  logic [3:0]  byte_enable,
    output logic [31:0] read_data,            // CPU: combinational (unchanged)
    input  logic [31:0] acc_addr0, acc_addr1, // accelerator channels
    input  logic        acc_oe0, acc_oe1,
    output logic [31:0] acc_rdata0, acc_rdata1 // registered, 1-cycle
);
    logic [31:0] memory [0:255];
    integer i;
    always_ff @(posedge clk) begin
        if (reset) for (i=0;i<256;i=i+1) memory[i] <= 32'b0;
        else if (mem_write) begin
            if (byte_enable[0]) memory[address[9:2]][7:0]   <= write_data[7:0];
            if (byte_enable[1]) memory[address[9:2]][15:8]  <= write_data[15:8];
            if (byte_enable[2]) memory[address[9:2]][23:16] <= write_data[23:16];
            if (byte_enable[3]) memory[address[9:2]][31:24] <= write_data[31:24];
        end
    end
    always_comb read_data = mem_read ? memory[address[9:2]] : 32'b0;
    always_ff @(posedge clk) begin
        acc_rdata0 <= acc_oe0 ? memory[acc_addr0[9:2]] : 32'b0;
        acc_rdata1 <= acc_oe1 ? memory[acc_addr1[9:2]] : 32'b0;
    end
endmodule
