`timescale 1ns/1ps

// EX-stage blocking controller for DOTACC.
//
// Contract: rs1 points to an argument block, rs2 is the element count, rd
// receives the scalar result.
//
//   [rs1 + 0]  base address of A
//   [rs1 + 4]  base address of B
//   [rs1 + 8]  result address, reserved and not read by this kernel
//
// The V1 controller intercepted DOTACC in ID and drained all three downstream
// valid bits, because its operands came straight from the register file's
// combinational read ports with no forwarding applied. Here the operands arrive
// already forwarded from EX, so that obligation is discharged by the forwarding
// network instead of by waiting. What the drain still has to cover is memory
// ordering: an older store in EX/MEM commits its write on the edge out of that
// stage, so S_DRAIN waits on ex_mem_valid alone before the argument block is
// read. The write-port obligation is covered separately at commit.

module accel_ex_controller #(
    parameter int DMEM_BYTES = 1024
) (
    input  logic        clk,
    input  logic        reset,

    // EX stage. custom_valid is id_ex_valid && id_ex_accel; the operands are
    // the forwarded EX values, not the raw ID/EX register contents.
    input  logic        custom_valid,
    input  logic [4:0]  custom_rd,
    input  logic [31:0] arg_ptr,
    input  logic [31:0] elem_count,

    // Older instructions still in flight. Separated because they gate
    // different things: stores must land before the argument read, the write
    // port must be free before the result is committed.
    input  logic        older_mem_busy,     // ex_mem_valid
    input  logic        older_wb_busy,      // mem_wb_valid

    // Argument block fetch over CPU port A. The port read is combinational, so
    // data comes back in the same cycle the address is driven.
    output logic        arg_read,
    output logic [31:0] arg_addr,
    input  logic [31:0] arg_rdata,

    // Accelerator
    output logic        accel_start,
    output logic [31:0] accel_a_base,
    output logic [31:0] accel_b_base,
    output logic [31:0] accel_n,
    input  logic        accel_done,
    input  logic [31:0] accel_result,

    // Pipeline control. cpu_hold freezes PC, IF/ID and ID/EX so DOTACC stays
    // in EX; ex_bubble keeps it from propagating into EX/MEM while it is held.
    output logic        cpu_hold,
    output logic        ex_bubble,

    // Register writeback
    output logic        commit_valid,
    output logic [4:0]  commit_rd,
    output logic [31:0] commit_data,

    output logic        arg_fault,
    output logic [2:0]  state_debug
);

    localparam logic [2:0]
        S_IDLE   = 3'd0,
        S_DRAIN  = 3'd1,
        S_ARG0   = 3'd2,
        S_ARG1   = 3'd3,
        S_LAUNCH = 3'd4,
        S_WAIT   = 3'd5,
        S_COMMIT = 3'd6;

    logic [2:0] state, next_state;

    logic [4:0]  saved_rd;
    logic [31:0] saved_n;
    logic [31:0] saved_ptr;
    logic [31:0] saved_a;
    logic [31:0] saved_b;
    logic [31:0] saved_result;
    logic        fault;

    // A misaligned or out-of-range pointer is rejected rather than masked. The
    // block is three words, of which two are read. This CPU has no trap
    // mechanism, so the instruction completes with rd = 0 and raises a sticky
    // flag; a real implementation would take an exception here.
    wire ptr_misaligned = (arg_ptr[1:0] != 2'b00);
    wire ptr_out_of_range = (arg_ptr + 32'd8) > DMEM_BYTES[31:0];
    wire ptr_bad = ptr_misaligned || ptr_out_of_range;
    wire zero_length = (elem_count == 32'd0);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state        <= S_IDLE;
            saved_rd     <= 5'd0;
            saved_n      <= 32'd0;
            saved_ptr    <= 32'd0;
            saved_a      <= 32'd0;
            saved_b      <= 32'd0;
            saved_result <= 32'd0;
            fault        <= 1'b0;
        end
        else begin
            state <= next_state;

            // Latch everything on entry. Once the pipeline is held these EX
            // values stay put, but latching keeps the controller independent of
            // that and is what lets ID/EX be released at commit.
            if (state == S_IDLE && custom_valid) begin
                saved_rd  <= custom_rd;
                saved_n   <= elem_count;
                saved_ptr <= arg_ptr;
                if (ptr_bad && !zero_length)
                    fault <= 1'b1;
            end

            if (state == S_ARG0) saved_a <= arg_rdata;
            if (state == S_ARG1) saved_b <= arg_rdata;

            if (state == S_WAIT && accel_done)
                saved_result <= accel_result;

            // A zero-length or faulted request produces zero without running
            // the accelerator, so the result register is cleared instead.
            if (state == S_DRAIN && next_state == S_COMMIT)
                saved_result <= 32'd0;
        end
    end

    always_comb begin
        next_state = state;

        case (state)
            S_IDLE:
                if (custom_valid)
                    next_state = S_DRAIN;

            // Older stores must have committed before the argument block is
            // read. ex_mem_valid is the only stage that can still have a
            // pending memory write once DOTACC occupies EX.
            S_DRAIN:
                if (!older_mem_busy)
                    next_state = (saved_n == 32'd0 || fault) ? S_COMMIT : S_ARG0;

            S_ARG0:   next_state = S_ARG1;
            S_ARG1:   next_state = S_LAUNCH;
            S_LAUNCH: next_state = S_WAIT;

            S_WAIT:
                if (accel_done)
                    next_state = S_COMMIT;

            // Hold the commit until the normal writeback port is free. During
            // an accelerator run MEM/WB has long since drained, but the
            // zero-length path reaches here in a few cycles and can collide.
            S_COMMIT:
                if (!older_wb_busy)
                    next_state = S_IDLE;

            default: next_state = S_IDLE;
        endcase
    end

    always_comb begin
        cpu_hold     = 1'b0;
        ex_bubble    = 1'b0;
        arg_read     = 1'b0;
        arg_addr     = 32'd0;
        accel_start  = 1'b0;
        commit_valid = 1'b0;

        case (state)
            S_IDLE: begin
                if (custom_valid) begin
                    cpu_hold  = 1'b1;
                    ex_bubble = 1'b1;
                end
            end

            S_DRAIN: begin
                cpu_hold  = 1'b1;
                ex_bubble = 1'b1;
            end

            S_ARG0: begin
                cpu_hold  = 1'b1;
                ex_bubble = 1'b1;
                arg_read  = 1'b1;
                arg_addr  = saved_ptr;
            end

            S_ARG1: begin
                cpu_hold  = 1'b1;
                ex_bubble = 1'b1;
                arg_read  = 1'b1;
                arg_addr  = saved_ptr + 32'd4;
            end

            S_LAUNCH: begin
                cpu_hold    = 1'b1;
                ex_bubble   = 1'b1;
                accel_start = 1'b1;
            end

            S_WAIT: begin
                cpu_hold  = 1'b1;
                ex_bubble = 1'b1;
            end

            // Release the hold so ID/EX takes the younger instruction waiting
            // in IF/ID on this edge, but keep the bubble so DOTACC itself never
            // reaches EX/MEM. Back-to-back DOTACC re-triggers from S_IDLE,
            // which is correct; a single DOTACC cannot re-trigger because
            // id_ex_valid is reloaded on the same edge.
            S_COMMIT: begin
                ex_bubble = 1'b1;
                if (!older_wb_busy)
                    commit_valid = 1'b1;
                else
                    cpu_hold = 1'b1;
            end

            default: ;
        endcase
    end

    assign accel_a_base = saved_a;
    assign accel_b_base = saved_b;
    assign accel_n      = saved_n;
    assign commit_rd    = saved_rd;
    assign commit_data  = saved_result;
    assign arg_fault    = fault;
    assign state_debug  = state;

endmodule
