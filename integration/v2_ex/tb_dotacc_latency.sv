`timescale 1ns/1ps

// Stage D: measure one complete DOTACC instruction inside the V2 CPU.
//
// Two boundaries are reported, both in CPU clock cycles.
//
//   accel_cycles   the cycle accel_start is asserted, to the cycle accel_done
//                  is asserted. This is the accelerator's own execution over
//                  the shared memory and nothing else.
//
//   issue_retire   the cycle DOTACC is first seen in EX (state IDLE with
//                  custom_valid high), to the cycle its result is written to rd
//                  (commit_valid high), counted inclusively. This is the whole
//                  instruction: pipeline blocking, drain, argument-block fetch,
//                  accelerator execution and architectural writeback.
//
// The program is identical for every variant and every element count apart
// from the count immediate, and a NOP sits before DOTACC so no older store is
// in EX/MEM. The CPU-side overhead is therefore the same in every run and the
// numbers are directly comparable.
//
// Build with -GN=<count>. The result is checked against the expected dot
// product; a measurement of a wrong computation would be meaningless.

/* verilator lint_off WIDTHEXPAND */

module tb_dotacc_latency #(
    parameter int N = 8
);

    logic clk = 0;
    logic reset = 1;
    always #5 clk = ~clk;

    riscv_cpu dut (.clk(clk), .reset(reset));

    localparam int ARG_BLOCK = 'h10;
    localparam int A_BASE    = 'h100;
    localparam int B_BASE    = 'h200;
    localparam logic [31:0] NOP = 32'h00000013;

    function automatic [31:0] enc_addi(input [4:0] rd, input [4:0] rs1, input [11:0] imm);
        enc_addi = {imm, rs1, 3'b000, rd, 7'b0010011};
    endfunction
    function automatic [31:0] enc_dotacc(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        enc_dotacc = {7'b0000000, rs2, rs1, 3'b000, rd, 7'b0001011};
    endfunction

    function automatic int a_val(input int i); return 2 * (i + 1); endfunction
    function automatic int b_val(input int i); return 8 - i;       endfunction

    int cycle = 0;
    int t_issue = -1, t_drain_end = -1, t_arg0 = -1;
    int t_start = -1, t_done = -1, t_commit = -1;

    always_ff @(posedge clk) begin
        if (!reset) begin
            cycle <= cycle + 1;
            if (t_issue  < 0 && dut.accel_state_debug == 3'd0
                && dut.id_ex_valid && dut.id_ex_accel)        t_issue  <= cycle;
            if (t_arg0   < 0 && dut.accel_state_debug == 3'd2) t_arg0   <= cycle;
            if (t_start  < 0 && dut.accel_start)               t_start  <= cycle;
            if (t_done   < 0 && dut.accel_done)                t_done   <= cycle;
            if (t_commit < 0 && dut.accel_commit_valid)        t_commit <= cycle;
        end
    end

    initial begin
        for (int i = 0; i < 256; i++) dut.imem_inst.memory[i] = NOP;
        for (int i = 0; i < 256; i++) dut.dmem_inst.memory[i] = 32'd0;
        dut.dmem_inst.memory[ARG_BLOCK >> 2]       = A_BASE;
        dut.dmem_inst.memory[(ARG_BLOCK >> 2) + 1] = B_BASE;
        for (int i = 0; i < N; i++) begin
            dut.dmem_inst.memory[(A_BASE >> 2) + i] = a_val(i);
            dut.dmem_inst.memory[(B_BASE >> 2) + i] = b_val(i);
        end

        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, N);
        dut.imem_inst.memory[2] = NOP;
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);

        repeat (2) @(negedge clk);
        reset = 0;

        fork
            begin wait (t_commit >= 0); @(posedge clk); end
            begin
                repeat (3000) @(posedge clk);
                $fatal(1, "FAIL n=%0d never retired", N);
            end
        join_any
        disable fork;

        begin
            automatic int expected = 0;
            automatic int got = $signed(dut.regfile_inst.registers[10]);
            for (int i = 0; i < N; i++) expected += a_val(i) * b_val(i);

            if (got !== expected)
                $fatal(1, "FAIL n=%0d result %0d expected %0d", N, got, expected);

            $display("MEASURE n=%0d accel_cycles=%0d issue_retire=%0d drain_to_arg0=%0d arg_to_start=%0d result=%0d",
                     N,
                     t_done - t_start,
                     t_commit - t_issue + 1,
                     t_arg0 - t_issue,
                     t_start - t_arg0,
                     got);
        end
        $finish;
    end

endmodule
