`timescale 1ns/1ps

// Shared data memory for the V2 CPU-accelerator integration.
//
// Port A serves the CPU and keeps the combinational read timing of the original
// data_memory.sv, because the pipeline consumes load data in the same cycle it
// drives the address (MEM stage). Registering port A would break the pipeline.
//
// Port B serves the Bambu accelerator and is REGISTERED: read data appears
// exactly one cycle after the address is presented. This is not a style choice.
// The generated accelerator ignores M_DataRdy and is statically scheduled
// against a one-cycle memory, so any other latency silently returns a wrong
// result (measured: 2 cycles gives 294 instead of 240, with no error). Port B
// must therefore never be stalled or arbitrated.
//
// The array is deliberately not reset. Clearing every word in a single cycle
// infers a flop array rather than a RAM, which would dominate the area and
// timing numbers in the ASIC flow. Testbenches preload through port A or
// $readmemh instead.
//
// DMEM_SIM_CLEAR_ON_RESET restores a reset clear for simulation only. The
// RV32I random regression runs hundreds of programs in one simulation and
// compares against a reference model whose memory is cleared per program, so
// without it the DUT carries data across programs and diverges. It is behind
// `ifdef so the synthesized RTL is unaffected; never define it for synthesis.
//
// Addresses are byte addresses. Only addr[AW+1:2] selects the word, so an
// access beyond the array wraps rather than faulting. That matches the
// behaviour of the original data_memory.sv and is relied on by neither side.

module dual_port_data_memory #(
    parameter int WORDS = 256
) (
    input  logic        clk,
`ifdef DMEM_SIM_CLEAR_ON_RESET
    input  logic        reset,
`endif

    // Port A: CPU. Combinational read.
    input  logic        cpu_read,
    input  logic        cpu_write,
    input  logic [31:0] cpu_addr,
    input  logic [31:0] cpu_wdata,
    input  logic [3:0]  cpu_be,
    output logic [31:0] cpu_rdata,

    // Port B: accelerator. Registered read, fixed one-cycle latency.
    input  logic        accel_read,
    input  logic        accel_write,
    input  logic [31:0] accel_addr,
    input  logic [31:0] accel_wdata,
    input  logic [3:0]  accel_be,
    output logic [31:0] accel_rdata
);

    localparam int AW = $clog2(WORDS);

    logic [31:0] memory [0:WORDS-1];

    logic [AW-1:0] cpu_index;
    logic [AW-1:0] accel_index;

    assign cpu_index   = cpu_addr[AW+1:2];
    assign accel_index = accel_addr[AW+1:2];

    // Writes. Both ports write on the rising edge. If the CPU and the
    // accelerator target the same word in the same cycle the CPU wins, so the
    // architectural store is never lost. In the integrated design this cannot
    // happen anyway: DOTACC holds the CPU for the whole accelerator run.
    logic accel_write_allowed;
    assign accel_write_allowed =
        accel_write && !(cpu_write && cpu_index == accel_index);

    always_ff @(posedge clk) begin
`ifdef DMEM_SIM_CLEAR_ON_RESET
        if (reset) begin
            for (int w = 0; w < WORDS; w++)
                memory[w] <= 32'b0;
        end
        else
`endif
        if (cpu_write) begin
            for (int b = 0; b < 4; b++)
                if (cpu_be[b])
                    memory[cpu_index][8*b +: 8] <= cpu_wdata[8*b +: 8];
        end

        if (accel_write_allowed) begin
            for (int b = 0; b < 4; b++)
                if (accel_be[b])
                    memory[accel_index][8*b +: 8] <= accel_wdata[8*b +: 8];
        end
    end

    // Port A read: combinational, as the CPU expects.
    always_comb begin
        cpu_rdata = cpu_read ? memory[cpu_index] : 32'b0;
    end

    // Port B read: registered. A read issued in cycle N returns in cycle N+1.
    // Read-before-write on a collision: a port A write committing on the same
    // edge is not visible to this read, so port B sees the previous value.
    always_ff @(posedge clk) begin
        if (accel_read)
            accel_rdata <= memory[accel_index];
        else
            accel_rdata <= 32'b0;
    end

endmodule
