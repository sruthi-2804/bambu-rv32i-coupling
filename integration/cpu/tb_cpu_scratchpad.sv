`timescale 1ns/1ps

module tb_cpu_scratchpad;

    logic clk = 0;
    logic reset = 1;

    always #5 clk = ~clk;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset)
    );

    integer i;
    integer pc_index;
    integer cycles;
    integer checks = 0;
    integer errors = 0;
    integer scratchpad_writes = 0;
    integer normal_writes = 0;

    logic finished;
    logic normal_load_seen;

    // Encode ADDI:addi rd, rs1, immediate
    function automatic [31:0] encode_addi(
        input [4:0] rd,
        input [4:0] rs1,
        input [11:0] imm
    );
        encode_addi = {
            imm,
            rs1,
            3'b000,
            rd,
            7'b0010011
        };
    endfunction

    // Encode SW:sw rs2, immediate(rs1)
    function automatic [31:0] encode_sw(
        input [4:0] rs2,
        input [4:0] rs1,
        input [11:0] imm
    );
        encode_sw = {
            imm[11:5],
            rs2,
            rs1,
            3'b010,
            imm[4:0],
            7'b0100011
        };
    endfunction

    // Encode LW:lw rd, immediate(rs1)

    function automatic [31:0] encode_lw(
        input [4:0] rd,
        input [4:0] rs1,
        input [11:0] imm
    );
        encode_lw = {
            imm,
            rs1,
            3'b010,
            rd,
            7'b0000011
        };
    endfunction

    // Monitor actual MEM-stage writes
    always @(posedge clk) begin
        if (!reset) begin
            if (dut.scratchpad_cpu_write_enable)
                scratchpad_writes = scratchpad_writes + 1;

            if (dut.normal_data_mem_write_enable)
                normal_writes = normal_writes + 1;
        end
    end

    // Verify one scratchpad element
    task automatic check_word(
        input integer index,
        input logic [31:0] expected
    );
        begin
            checks = checks + 1;

            if (dut.cpu_spad_inst.mem[index] !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: scratchpad[%0d] expected=%0d actual=%0d",
                    index,
                    expected,
                    dut.cpu_spad_inst.mem[index]
                );
            end
            else begin
                $display(
                    "PASS: scratchpad[%0d] = %0d",
                    index,
                    expected
                );
            end
        end
    endtask

    initial begin
        $dumpfile("cpu_scratchpad.vcd");
        $dumpvars(0, tb_cpu_scratchpad);

        finished = 0;
        normal_load_seen = 0;

        // Wait for the instruction memory's own initialization before installing our program.
        #1;

        // Fill program memory with NOP instructions.
        for (i = 0; i < 256; i = i + 1)
            dut.imem_inst.memory[i] = 32'h00000013;

        pc_index = 0;

        // x1 = address of array A, 0x40
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd1, 5'd0, 12'd64);
        pc_index = pc_index + 1;

        // x2 = address of array B, 0x60
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd2, 5'd0, 12'd96);
        pc_index = pc_index + 1;

        // Initialize all 8 pairs using CPU instructions.
        // A = [1,2,3,4,5,6,7,8]
        // B = [2,3,4,5,6,7,8,9]

        for (i = 0; i < 8; i = i + 1) begin

            // x3 = A[i]
            dut.imem_inst.memory[pc_index] =
                encode_addi(5'd3, 5'd0, i + 1);
            pc_index = pc_index + 1;

            // SW x3, 4*i(x1)
            dut.imem_inst.memory[pc_index] =
                encode_sw(5'd3, 5'd1, 4*i);
            pc_index = pc_index + 1;

            // x4 = B[i]
            dut.imem_inst.memory[pc_index] =
                encode_addi(5'd4, 5'd0, i + 2);
            pc_index = pc_index + 1;

            // SW x4, 4*i(x2)
            dut.imem_inst.memory[pc_index] =
                encode_sw(5'd4, 5'd2, 4*i);
            pc_index = pc_index + 1;

        end

        // Also verify that ordinary data memory still works. x6 = 77
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd6, 5'd0, 12'd77);
        pc_index = pc_index + 1;

        // Store 77 at ordinary memory address 0x80.
        dut.imem_inst.memory[pc_index] =
            encode_sw(5'd6, 5'd0, 12'd128);
        pc_index = pc_index + 1;

        // Load 77 back into x7.
        dut.imem_inst.memory[pc_index] =
            encode_lw(5'd7, 5'd0, 12'd128);
        pc_index = pc_index + 1;

        // Sentinel instruction: x31 = 1 Indicates that the program reached its end.
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd31, 5'd0, 12'd1);
        pc_index = pc_index + 1;
        
        // Allow base-address register writes to complete. NOP = ADDI x0, x0, 0
        dut.imem_inst.memory[pc_index] = 32'h00000013;
        pc_index = pc_index + 1;

        dut.imem_inst.memory[pc_index] = 32'h00000013;
        pc_index = pc_index + 1;
        $display("Program loaded: %0d instructions", pc_index);

        // Keep CPU in reset for two clock edges.
        repeat (2) @(negedge clk);

        reset = 0;

        // Execute the real CPU program.

        cycles = 0;

        while (!finished && cycles < 250) begin
            @(negedge clk);
            cycles = cycles + 1;

            // Observe the result of the ordinary LW.
            if (dut.mem_wb_valid &&
                dut.mem_wb_reg_write &&
                dut.mem_wb_rd == 5'd7) begin

                normal_load_seen = 1;

                checks = checks + 1;
                if (dut.write_data !== 32'd77) begin
                    errors = errors + 1;
                    $display(
                        "FAIL: normal LW returned %0d, expected 77",
                        dut.write_data
                    );
                end
                else
                    $display("PASS: ordinary LW returned 77");
            end

            if (dut.mem_wb_valid &&
                dut.mem_wb_reg_write &&
                dut.mem_wb_rd == 5'd31 &&
                dut.write_data == 32'd1) begin
                finished = 1;
            end
        end

        
        // Verify completion and memory contents.

        checks = checks + 1;

        if (!finished) begin
            errors = errors + 1;
            $display("FAIL: CPU program timeout");
        end
        else
            $display("PASS: CPU program completed");

        // Check A and B in scratchpad.
        for (i = 0; i < 8; i = i + 1) begin
            check_word(i, i + 1);
            check_word(i + 8, i + 2);
        end

        // Original data memory in the window must
        // remain untouched by the redirected stores.
        for (i = 16; i < 32; i = i + 1) begin
            checks = checks + 1;

            if (dut.dmem_inst.memory[i] !== 32'd0) begin
                errors = errors + 1;
                $display(
                    "FAIL: original memory[%0d] was modified",
                    i
                );
            end
        end

        // Original data memory must accept a regular store.
        checks = checks + 1;

        if (dut.dmem_inst.memory[32] !== 32'd77) begin
            errors = errors + 1;
            $display("FAIL: normal data-memory store");
        end
        else
            $display("PASS: normal data-memory store");

        checks = checks + 1;
        if (!normal_load_seen) begin
            errors = errors + 1;
            $display("FAIL: normal data-memory load not observed");
        end

        checks = checks + 1;
        if (scratchpad_writes !== 16) begin
            errors = errors + 1;
            $display(
                "FAIL: Expected 16 scratchpad writes, got %0d",
                scratchpad_writes
            );
        end
        else
            $display("PASS: Exactly 16 scratchpad writes");

        checks = checks + 1;
        if (normal_writes !== 1) begin
            errors = errors + 1;
            $display(
                "FAIL: Expected 1 normal-memory write, got %0d",
                normal_writes
            );
        end
        else
            $display("PASS: Exactly 1 normal-memory write");

        $display("CPU cycles:        %0d", cycles);
        $display("Checks:            %0d", checks);
        $display("Errors:            %0d", errors);
        $display("Scratchpad writes: %0d", scratchpad_writes);
        $display("Normal writes:     %0d", normal_writes);

        if (errors == 0)
            $display("CPU SCRATCHPAD TEST: ALL PASS");
        else
            $fatal(1, "CPU SCRATCHPAD TEST FAILED");

        $finish;
    end

endmodule
