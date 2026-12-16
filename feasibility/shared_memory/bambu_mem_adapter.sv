`timescale 1ns/1ps

// Bridges the Bambu MEM_ACC_11 single-channel memory port to port B of
// dual_port_data_memory.
//
// Everything on the request and read-data paths is combinational on purpose.
// The memory's port B already supplies the one cycle of read latency the
// accelerator was scheduled for, so the adapter must not add another. A single
// register anywhere in these paths shifts the data out from under the
// accelerator's fixed schedule and silently corrupts the result.
//
// Protocol facts this implements, all read out of the generated RTL and
// confirmed in tb_bambu_protocol_trace.sv:
//
//   mout_data_ram_size  access width in BITS (32 for a word), not bytes
//   mout_addr           full byte address in the accelerator's address space
//   mout_oe / mout_we   never legally asserted together
//   m_datardy           IGNORED by this accelerator (see below)
//
// m_datardy is driven correctly anyway rather than tied high. The generated
// BMEMORY_CTRL_3 takes it as an input and never references it, so this
// accelerator does not observe it, but a configuration that does would need a
// truthful response strobe and a hardcoded value would be wrong. It is asserted
// one cycle after an accepted request, matching when the data is actually
// valid.
//
// ACCEL_ADDR_BASE exists because Bambu's own testbench memory model only
// answers addresses at or above 0x40000000 and drops everything below. That
// bound belongs to the model, not to the accelerator: `a` and `b` are runtime
// pointer arguments, so the accelerator drives whatever base the controller
// hands it. In the integrated design the controller passes CPU-native data
// memory addresses and this parameter stays 0. It is kept, and exercised in the
// testbench, so a future configuration that bakes in a base offset can be
// retargeted without touching the datapath.

module bambu_mem_adapter #(
    parameter logic [31:0] ACCEL_ADDR_BASE = 32'h0000_0000,
    parameter int          WORDS           = 256
) (
    input  logic        clk,
    input  logic        reset,          // active high, CPU convention

    // Bambu accelerator side
    input  logic        mout_oe,
    input  logic        mout_we,
    input  logic [31:0] mout_addr,
    input  logic [31:0] mout_wdata,
    input  logic [5:0]  mout_size,
    output logic [31:0] m_rdata,
    output logic        m_datardy,

    // Shared memory port B side
    output logic        accel_read,
    output logic        accel_write,
    output logic [31:0] accel_addr,
    output logic [31:0] accel_wdata,
    output logic [3:0]  accel_be,
    input  logic [31:0] accel_rdata,

    // Raised and held if the accelerator ever addresses outside the array, so
    // a silently wrapped access shows up as a test failure instead of bad data.
    output logic        range_error
);

    logic [31:0] local_addr;
    logic        in_range;

    assign local_addr = mout_addr - ACCEL_ADDR_BASE;
    assign in_range   = (local_addr >> 2) < WORDS;

    assign accel_addr  = local_addr;
    assign accel_wdata = mout_wdata;

    assign accel_read  = mout_oe && in_range;
    assign accel_write = mout_we && in_range;

    // Byte enables from the access width in bits, placed by the byte offset.
    // The dot-product kernel only ever issues 32-bit accesses; the narrower
    // cases are here so the adapter is correct for kernels that do not.
    always_comb begin
        unique case (mout_size)
            6'd8:  accel_be = 4'b0001 << local_addr[1:0];
            6'd16: accel_be = 4'b0011 << {local_addr[1], 1'b0};
            6'd32: accel_be = 4'b1111;
            default: accel_be = 4'b1111;
        endcase
    end

    // Port B returns read data one cycle after the request, combinationally
    // forwarded here.
    assign m_rdata = accel_rdata;

    // Response strobe, aligned with when accel_rdata is actually valid.
    always_ff @(posedge clk) begin
        if (reset)
            m_datardy <= 1'b0;
        else
            m_datardy <= (mout_oe || mout_we) && in_range;
    end

    always_ff @(posedge clk) begin
        if (reset)
            range_error <= 1'b0;
        else if ((mout_oe || mout_we) && !in_range)
            range_error <= 1'b1;
    end

    // The reference model treats a simultaneous read and write as fatal.
    // synthesis translate_off
    always_ff @(posedge clk) begin
        if (!reset && mout_oe && mout_we)
            $fatal(1, "bambu_mem_adapter: mout_oe and mout_we asserted together");
    end
    // synthesis translate_on

endmodule
