`timescale 1ns/1ps

module tb_cpu_bambu_timing;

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

    // DOTACC encoding: rd = dot(rs1, rs2)
    function automatic [31:0] encode_dotacc(
        input [4:0] dst,
        input [4:0] src_a,
        input [4:0] src_b
    );
        encode_dotacc = {7'b0000000, src_b, src_a,
                         3'b000, dst, 7'b0001011};
    endfunction

    integer accelerator_launches = 0;
    integer accelerator_commits = 0;
    integer accelerator_hold_cycles = 0;
    integer accelerator_reads = 0;
    integer unexpected_accel_writes = 0;
    integer cpu_write_collisions = 0;
    integer invalid_commit_overlap = 0;
    logic [31:0] pc_held_prev;
    logic prior_hold = 0;
    integer bad_pc_hold = 0;

    // Monitor actual MEM-stage writes
    always @(posedge clk) begin
        if (!reset) begin
            if (dut.scratchpad_cpu_write_enable)
                scratchpad_writes = scratchpad_writes + 1;

            if (dut.normal_data_mem_write_enable)
                normal_writes = normal_writes + 1;
            if (dut.accel_start)
                accelerator_launches = accelerator_launches + 1;
            if (dut.accel_commit_valid)
                accelerator_commits = accelerator_commits + 1;
            if (dut.accel_cpu_hold)
                accelerator_hold_cycles = accelerator_hold_cycles + 1;
            if (dut.bambu_mem_oe == 2'b11)
                accelerator_reads = accelerator_reads + 1;
            if (dut.bambu_mem_we !== 2'b00)
                unexpected_accel_writes = unexpected_accel_writes + 1;
            if (dut.accel_commit_valid && dut.mem_wb_valid && dut.mem_wb_reg_write)
                invalid_commit_overlap = invalid_commit_overlap + 1;
            if (dut.scratchpad_cpu_write_enable && (dut.bambu_mem_oe != 2'b00))
                cpu_write_collisions = cpu_write_collisions + 1;
            if (prior_hold && dut.pc_value !== pc_held_prev && !dut.control_flush)
                bad_pc_hold = bad_pc_hold + 1;
            prior_hold <= dut.accel_cpu_hold;
            pc_held_prev <= dut.pc_value;
        end
    end


    // Cycle measurements for the blocking interface.
    integer sample_cycle = 0;
    integer state_cycles [0:4];
    integer hold_idle_cycles = 0;
    integer start_cycle = -1;
    integer done_cycle = -1;
    integer commit_cycle = -1;
    integer first_hold_cycle = -1;
    integer last_hold_cycle = -1;
    integer state_errors = 0;
    integer trace_file;
    integer j;

    initial begin
        for (j = 0; j < 5; j = j + 1)
            state_cycles[j] = 0;
        trace_file = $fopen("dotacc_timing.csv", "w");
        if (trace_file == 0)
            $fatal(1, "Cannot open dotacc_timing.csv");
        $fdisplay(trace_file,
            "cycle,pc,state,hold,bubble,start,done,commit,read_pair,older_busy");
    end

    always @(posedge clk) begin
        if (!reset) begin
            sample_cycle = sample_cycle + 1;
            if (dut.accel_state_debug <= 3'd4)
                state_cycles[dut.accel_state_debug] =
                    state_cycles[dut.accel_state_debug] + 1;
            else
                state_errors = state_errors + 1;

            if (dut.accel_cpu_hold) begin
                if (first_hold_cycle < 0)
                    first_hold_cycle = sample_cycle;
                last_hold_cycle = sample_cycle;
                if (dut.accel_state_debug == 3'd0)
                    hold_idle_cycles = hold_idle_cycles + 1;
            end
            if (dut.accel_start && start_cycle < 0)
                start_cycle = sample_cycle;
            if (dut.accel_done && done_cycle < 0)
                done_cycle = sample_cycle;
            if (dut.accel_commit_valid && commit_cycle < 0)
                commit_cycle = sample_cycle;

            $fdisplay(trace_file, "%0d,%08h,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                sample_cycle, dut.pc_value, dut.accel_state_debug,
                dut.accel_cpu_hold, dut.accel_cpu_bubble,
                dut.accel_start, dut.accel_done, dut.accel_commit_valid,
                dut.bambu_mem_oe == 2'b11,
                dut.id_ex_valid || dut.ex_mem_valid || dut.mem_wb_valid);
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
        $dumpfile("cpu_bambu_timing.vcd");
        $dumpvars(0, tb_cpu_bambu_timing);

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

        // Let the address registers reach writeback before the stores.
        dut.imem_inst.memory[pc_index] = 32'h00000013;
        pc_index = pc_index + 1;
        dut.imem_inst.memory[pc_index] = 32'h00000013;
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

        // Dot product result goes to x10.
        dut.imem_inst.memory[pc_index] =
            encode_dotacc(5'd10, 5'd1, 5'd2);
        pc_index = pc_index + 1;

        // Check a dependent instruction.
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd13, 5'd10, 12'd5);
        pc_index = pc_index + 1;

        // Store the result at 0x84.
        dut.imem_inst.memory[pc_index] =
            encode_sw(5'd10, 5'd0, 12'd132);
        pc_index = pc_index + 1;

        // Sentinel instruction: x31 = 1 Indicates that the program reached its end.
        dut.imem_inst.memory[pc_index] =
            encode_addi(5'd31, 5'd0, 12'd1);
        pc_index = pc_index + 1;

        $display("Program loaded: %0d instructions", pc_index);

        // Keep CPU in reset for two clock edges.
        repeat (2) @(negedge clk);

        reset = 0;

        // Execute the real CPU program.

        cycles = 0;

        while (!finished && cycles < 400) begin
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
        if (normal_writes !== 2) begin
            errors = errors + 1;
            $display(
                "FAIL: Expected 2 normal-memory writes, got %0d",
                normal_writes
            );
        end
        else
            $display("PASS: Exactly 2 normal-memory writes");

        checks = checks + 1;
        if (accelerator_launches !== 1) begin
            errors = errors + 1;
            $display("FAIL: expected 1 launch, got %0d", accelerator_launches);
        end else $display("PASS: one DOTACC launch");

        checks = checks + 1;
        if (accelerator_commits !== 1) begin
            errors = errors + 1;
            $display("FAIL: expected 1 commit, got %0d", accelerator_commits);
        end else $display("PASS: one DOTACC commit");

        checks = checks + 1;
        if (accelerator_reads !== 8) begin
            errors = errors + 1;
            $display("FAIL: expected 8 read pairs, got %0d", accelerator_reads);
        end else $display("PASS: eight paired Bambu reads");

        checks = checks + 1;
        if (accelerator_hold_cycles <= 0) begin
            errors = errors + 1;
            $display("FAIL: CPU was never held");
        end else $display("PASS: CPU held %0d cycles", accelerator_hold_cycles);

        checks = checks + 1;
        if (dut.regfile_inst.registers[10] !== 32'd240) begin
            errors = errors + 1;
            $display("FAIL: register x10 expected 240, got %0d",
                     dut.regfile_inst.registers[10]);
        end else $display("PASS: x10 = 240");

        checks = checks + 1;
        if (dut.regfile_inst.registers[13] !== 32'd245) begin
            errors = errors + 1;
            $display("FAIL: dependent register x13 expected 245, got %0d",
                     dut.regfile_inst.registers[13]);
        end else $display("PASS: dependent x13 = 245");

        checks = checks + 1;
        if (dut.dmem_inst.memory[33] !== 32'd240) begin
            errors = errors + 1;
            $display("FAIL: data memory [33] expected 240");
        end else $display("PASS: normal data memory [33] = 240");

        checks = checks + 1;
        if (unexpected_accel_writes !== 0) begin
            errors = errors + 1;
            $display("FAIL: unexpected accelerator writes = %0d", unexpected_accel_writes);
        end else $display("PASS: no Bambu memory write requests");

        checks = checks + 1;
        if (cpu_write_collisions !== 0) begin
            errors = errors + 1;
            $display("FAIL: CPU/Bambu memory access overlap=%0d", cpu_write_collisions);
        end else $display("PASS: no simultaneous CPU write and Bambu read");

        checks = checks + 1;
        if (invalid_commit_overlap !== 0) begin
            errors = errors + 1;
            $display("FAIL: register write-port overlap=%0d", invalid_commit_overlap);
        end else $display("PASS: no register write-port contention");

        checks = checks + 1;
        if (bad_pc_hold !== 0) begin
            errors = errors + 1;
            $display("FAIL: PC changed during hold %0d times", bad_pc_hold);
        end else $display("PASS: PC held during blocking operation");

        $display("Accelerator launches: %0d", accelerator_launches);
        $display("Accelerator commits: %0d", accelerator_commits);
        $display("Paired read cycles: %0d", accelerator_reads);
        $display("CPU cycles:        %0d", cycles);
        $display("Checks:            %0d", checks);
        $display("Errors:            %0d", errors);
        $display("Scratchpad writes: %0d", scratchpad_writes);
        $display("Normal writes:     %0d", normal_writes);

        $display("--- DOTACC timing (sampled on rising edges) ---");
        $display("First hold cycle:   %0d", first_hold_cycle);
        $display("Last hold cycle:    %0d", last_hold_cycle);
        $display("IDLE+hold cycles:   %0d", hold_idle_cycles);
        $display("DRAIN cycles:       %0d", state_cycles[1]);
        $display("LAUNCH cycles:      %0d", state_cycles[2]);
        $display("WAIT cycles:        %0d", state_cycles[3]);
        $display("COMMIT cycles:      %0d", state_cycles[4]);
        $display("Start cycle:        %0d", start_cycle);
        $display("Done cycle:         %0d", done_cycle);
        $display("Commit cycle:       %0d", commit_cycle);
        if (start_cycle >= 0 && done_cycle >= 0)
            $display("Start-to-done:      %0d sampled cycles", done_cycle-start_cycle);
        if (done_cycle >= 0 && commit_cycle >= 0)
            $display("Done-to-commit:    %0d sampled cycles", commit_cycle-done_cycle);
        if (accelerator_hold_cycles != hold_idle_cycles + state_cycles[1] +
                state_cycles[2] + state_cycles[3]) begin
            errors = errors + 1;
            $display("FAIL: state hold breakdown does not match total");
        end
        if (state_errors != 0) begin
            errors = errors + 1;
            $display("FAIL: invalid controller state observed");
        end
        $fclose(trace_file);

        if (errors == 0)
            $display("CPU + BAMBU INTEGRATION: ALL PASS");
        else
            $fatal(1, "CPU + BAMBU INTEGRATION FAILED");

        $finish;
    end

endmodule
