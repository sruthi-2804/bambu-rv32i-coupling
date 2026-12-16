`timescale 1ns/1ps

// Power-up check, four-state. Every register in the accelerator that relies on
// an initialiser rather than a reset is set to X at time zero, including the
// FSM state. The question is whether asserting reset is enough to recover a
// correct DOTACC, or whether the dead reset ports in Bambu's register_STD and
// register_SE primitives leave the datapath indeterminate.
//
// Icarus is used because it is four-state; Verilator would optimise the X away.

module tb_powerup;

    logic clk = 0;
    logic reset = 1;
    always #5 clk = ~clk;

    riscv_cpu dut (.clk(clk), .reset(reset));

    localparam ARG_BLOCK = 'h10;
    localparam A_BASE    = 'h100;
    localparam B_BASE    = 'h200;
    localparam NOP       = 32'h00000013;

    integer i;
    reg [31:0] result;

    // Residual risk from an unknown power-up state: the accelerator FSM walks
    // back to idle on its own, but if it drives a memory write on the way it
    // would clobber operands the CPU already stored. Count any accelerator
    // write issued before the first launch.
    integer stray_writes = 0;
    reg launched = 0;
    always @(posedge clk) begin
        if (!reset) begin
            if (dut.accel_start) launched <= 1;
            if (!launched && dut.accel_mem_write) stray_writes <= stray_writes + 1;
        end
    end

    initial begin
        for (i = 0; i < 256; i = i + 1) dut.imem_inst.memory[i] = NOP;
        for (i = 0; i < 256; i = i + 1) dut.dmem_inst.memory[i] = 32'd0;

        dut.dmem_inst.memory[ARG_BLOCK >> 2]       = A_BASE;
        dut.dmem_inst.memory[(ARG_BLOCK >> 2) + 1] = B_BASE;
        for (i = 0; i < 8; i = i + 1) begin
            dut.dmem_inst.memory[(A_BASE >> 2) + i] = 2 * (i + 1);
            dut.dmem_inst.memory[(B_BASE >> 2) + i] = 8 - i;
        end

        // addi x1, x0, ARG_BLOCK ; addi x2, x0, 8 ; nop ; dotacc x10, x1, x2
        dut.imem_inst.memory[0] = {12'(ARG_BLOCK), 5'd0, 3'b000, 5'd1, 7'b0010011};
        dut.imem_inst.memory[1] = {12'd8, 5'd0, 3'b000, 5'd2, 7'b0010011};
        dut.imem_inst.memory[2] = NOP;
        dut.imem_inst.memory[3] = {7'b0000000, 5'd2, 5'd1, 3'b000, 5'd10, 7'b0001011};

        // Reset is held four cycles, matching the random suite's sequence.
        repeat (4) @(negedge clk);
        reset = 0;

        repeat (200) @(posedge clk);

        result = dut.regfile_inst.registers[10];
        $display("x10 = %0d (raw %h)", $signed(result), result);

        if (^result === 1'bx) begin
            $display("FAIL power-up X reached the architectural result");
            $fatal(1, "x10 contains X");
        end
        if ($signed(result) !== 240) begin
            $display("FAIL expected 240, got %0d", $signed(result));
            $fatal(1, "wrong result after X power-up");
        end

        $display("stray accelerator writes before first launch: %0d", stray_writes);
        if (stray_writes != 0)
            $fatal(1, "power-up walk wrote to shared memory %0d times", stray_writes);

        $display("PASS reset recovers a correct DOTACC from an all-X power-up");
        $finish;
    end

endmodule
