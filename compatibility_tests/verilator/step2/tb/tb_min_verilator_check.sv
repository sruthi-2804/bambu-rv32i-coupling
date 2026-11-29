`timescale 1ns / 1ps
//=====================================================================
// Minimal standalone Verilator compatibility testbench.
//
// Created for Step 2 of the Bambu feasibility study. Lives ONLY in
// compatibility_tests/verilator/step2/tb/ and modifies no RTL and no
// file in the original repository.
//
// Purpose: demonstrate, in one observable place, the five behaviours
// Step 2 requires:
//   (1) clock and reset operation
//   (2) instruction execution
//   (3) register writeback
//   (4) correct program-counter progression
//   (5) a load/store operation
//
// Program under test (written into imem while reset is asserted):
//   0: ADDI x1, x0, 10        x1 = 10
//   1: ADDI x2, x0, 20        x2 = 20
//   2: ADD  x3, x1, x2        x3 = 30   (exercises forwarding)
//   3: SW   x3, 0(x0)         dmem[0] = 30
//   4: LW   x4, 0(x0)         x4 = 30
//   5+: NOP
// No branches or jumps, so the PC must advance strictly by 4 every
// cycle - which is what makes the PC check meaningful.
//=====================================================================

module tb_min_verilator_check;

    logic clk;
    logic reset;

    int errors = 0;
    int checks = 0;

    riscv_cpu dut (.clk(clk), .reset(reset));

    // ---------------- (1) clock ----------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task automatic chk(input logic cond, input string what);
        checks++;
        if (!cond) begin
            errors++;
            $display("FAIL: %s", what);
        end
        else $display("PASS: %s", what);
    endtask

    // PC trace captured after reset release
    localparam int TRACE = 8;
    logic [31:0] pc_trace [0:TRACE-1];
    int          pc_idx = 0;
    logic        tracing = 1'b0;

    always @(posedge clk) begin
        if (tracing && pc_idx < TRACE) begin
            pc_trace[pc_idx] <= dut.pc_value;
            pc_idx <= pc_idx + 1;
        end
    end

    initial begin
        // ---------------- (1) reset ----------------
        reset = 1'b1;
        @(negedge clk);

        // Load the program while held in reset.
        dut.imem_inst.memory[0] = 32'h00A00093; // ADDI x1, x0, 10
        dut.imem_inst.memory[1] = 32'h01400113; // ADDI x2, x0, 20
        dut.imem_inst.memory[2] = 32'h002081B3; // ADD  x3, x1, x2
        dut.imem_inst.memory[3] = 32'h00302023; // SW   x3, 0(x0)
        dut.imem_inst.memory[4] = 32'h00002203; // LW   x4, 0(x0)
        for (int i = 5; i < 24; i++)
            dut.imem_inst.memory[i] = 32'h00000013; // NOP

        @(negedge clk);
        $display("==== reset state ====");
        chk(dut.pc_value === 32'h0,                  "reset holds PC at 0");
        chk(dut.regfile_inst.registers[1] === 32'h0, "reset clears x1");
        chk(dut.regfile_inst.registers[3] === 32'h0, "reset clears x3");

        // Release reset, begin PC tracing on the same edge.
        tracing = 1'b1;
        reset   = 1'b0;

        // Let the program run well past the 5-stage drain.
        repeat (40) @(posedge clk);

        // ---------------- (4) PC progression ----------------
        $display("==== program-counter progression ====");
        for (int i = 0; i < TRACE; i++)
            $display("  cycle %0d: PC = 0x%08h", i, pc_trace[i]);
        for (int i = 1; i < TRACE; i++)
            chk(pc_trace[i] === pc_trace[i-1] + 32'd4,
                $sformatf("PC advanced by 4 at trace step %0d (0x%08h -> 0x%08h)",
                          i, pc_trace[i-1], pc_trace[i]));

        // ---------------- (2)(3) execution + writeback ----------------
        $display("==== instruction execution / register writeback ====");
        chk(dut.regfile_inst.registers[1] === 32'd10, "ADDI x1,x0,10 wrote back 10");
        chk(dut.regfile_inst.registers[2] === 32'd20, "ADDI x2,x0,20 wrote back 20");
        chk(dut.regfile_inst.registers[3] === 32'd30, "ADD  x3,x1,x2 wrote back 30 (forwarded)");
        chk(dut.regfile_inst.registers[0] === 32'd0,  "x0 remains hardwired to zero");

        // ---------------- (5) load / store ----------------
        $display("==== load / store ====");
        chk(dut.dmem_inst.memory[0] === 32'd30, "SW x3,0(x0) stored 30 into dmem[0]");
        chk(dut.regfile_inst.registers[4] === 32'd30, "LW x4,0(x0) loaded 30 back into x4");

        $display("==== minimal verilator check: %0d checks, %0d errors ====", checks, errors);
        if (errors == 0) $display("MIN_VERILATOR_TB: ALL PASS");
        else             $display("MIN_VERILATOR_TB: FAILED");
        $finish;
    end

endmodule
