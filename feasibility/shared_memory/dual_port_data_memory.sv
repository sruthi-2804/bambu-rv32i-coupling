`timescale 1ns/1ps

module dual_port_data_memory (
    input  logic        clk,
    input  logic        reset,

    // Port A: CPU
    input  logic        cpu_read,
    input  logic        cpu_write,
    input  logic [31:0] cpu_addr,
    input  logic [31:0] cpu_wdata,
    input  logic [3:0]  cpu_be,
    output logic [31:0] cpu_rdata,

    // Port B: Bambu accelerator
    input  logic        accel_read,
    input  logic        accel_write,
    input  logic [31:0] accel_addr,
    input  logic [31:0] accel_wdata,
    input  logic [3:0]  accel_be,
    output logic [31:0] accel_rdata
);

    logic [31:0] memory [0:255];
    integer i;

    // Writes happen on the rising clock edge.
    always_ff @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 256; i = i + 1)
                memory[i] <= 32'b0;
        end else begin
            if (cpu_write) begin
                for (int b = 0; b < 4; b++)
                    if (cpu_be[b])
                        memory[cpu_addr[9:2]][8*b +: 8]
                            <= cpu_wdata[8*b +: 8];
            end

            // CPU wins if both ports write the same word.
            if (accel_write &&
                !(cpu_write && cpu_addr[9:2] == accel_addr[9:2])) begin
                for (int b = 0; b < 4; b++)
                    if (accel_be[b])
                        memory[accel_addr[9:2]][8*b +: 8]
                            <= accel_wdata[8*b +: 8];
            end
        end
    end

    // Reads are combinational, matching the original CPU memory.
    always_comb begin
        cpu_rdata = cpu_read ? memory[cpu_addr[9:2]] : 32'b0;
        accel_rdata = accel_read ? memory[accel_addr[9:2]] : 32'b0;
    end

endmodule
