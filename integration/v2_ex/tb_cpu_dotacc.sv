`timescale 1ns/1ps

// Stage B integration test: DOTACC executing in the EX stage of the real
// pipeline, against a verified V2 accelerator over the shared data memory.
//
// Operands reach the accelerator only through the shared memory, and the
// argument block is read through CPU port A by the controller, so this
// exercises the whole path rather than any part of it in isolation.

/* verilator lint_off WIDTHEXPAND */

module tb_cpu_dotacc;

    logic clk = 0;
    logic reset = 1;

    always #5 clk = ~clk;

    riscv_cpu dut (.clk(clk), .reset(reset));

    // Memory layout.
    localparam int ARG_BLOCK = 'h10;    // [0x10]=A base, [0x14]=B base
    localparam int A_BASE    = 'h100;
    localparam int B_BASE    = 'h200;

    int errors = 0;
    int checks = 0;
    int launches = 0;
    int commits = 0;

    // Count accelerator launches and register writebacks over a whole program.
    always_ff @(posedge clk) begin
        if (!reset) begin
            if (dut.accel_start)        launches <= launches + 1;
            if (dut.accel_commit_valid) commits  <= commits + 1;
        end
    end

    // Port A must stay idle while the accelerator runs. A CPU access during the
    // run would silently corrupt the result: the accelerator ignores M_DataRdy,
    // so there is no stall and no error, just a wrong answer.
    int port_a_during_run = 0;
    always_ff @(posedge clk) begin
        if (!reset && dut.accel_state_debug == 3'd5
            && (dut.ex_mem_valid && (dut.ex_mem_mem_read || dut.ex_mem_mem_write)))
            port_a_during_run <= port_a_during_run + 1;
    end

    // Direct check of the memory-ordering guarantee, rather than inferring it
    // from the result. No store may still be sitting in EX/MEM once the
    // controller starts reading the argument block. Cumulative over every
    // program in this file.
    int store_pending_at_arg = 0;
    always_ff @(posedge clk) begin
        if (!reset && dut.accel_arg_read
            && dut.ex_mem_valid && dut.ex_mem_mem_write)
            store_pending_at_arg <= store_pending_at_arg + 1;
    end

    function automatic [31:0] enc_addi(input [4:0] rd, input [4:0] rs1, input [11:0] imm);
        enc_addi = {imm, rs1, 3'b000, rd, 7'b0010011};
    endfunction

    function automatic [31:0] enc_sw(input [4:0] rs2, input [4:0] rs1, input [11:0] imm);
        enc_sw = {imm[11:5], rs2, rs1, 3'b010, imm[4:0], 7'b0100011};
    endfunction

    function automatic [31:0] enc_lw(input [4:0] rd, input [4:0] rs1, input [11:0] imm);
        enc_lw = {imm, rs1, 3'b010, rd, 7'b0000011};
    endfunction

    function automatic [31:0] enc_bne(input [4:0] rs1, input [4:0] rs2, input [12:0] imm);
        enc_bne = {imm[12], imm[10:5], rs2, rs1, 3'b001,
                   imm[4:1], imm[11], 7'b1100011};
    endfunction

    function automatic [31:0] enc_dotacc(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        enc_dotacc = {7'b0000000, rs2, rs1, 3'b000, rd, 7'b0001011};
    endfunction

    localparam logic [31:0] NOP = 32'h00000013;

    function automatic int a_val(input int i); return 2 * (i + 1); endfunction
    function automatic int b_val(input int i); return 8 - i;       endfunction

    function automatic int expected_dot(input int n);
        int acc = 0;
        for (int i = 0; i < n; i++) acc += a_val(i) * b_val(i);
        return acc;
    endfunction

    // Fill instruction memory with NOPs and the data memory with the operand
    // arrays and the argument block. The shared memory has no reset clear, so
    // every location this test relies on is written here explicitly.
    task automatic init_memory(input int n);
        for (int i = 0; i < 256; i++) dut.imem_inst.memory[i] = NOP;
        for (int i = 0; i < 256; i++) dut.dmem_inst.memory[i] = 32'd0;
        dut.dmem_inst.memory[ARG_BLOCK >> 2]     = A_BASE;
        dut.dmem_inst.memory[(ARG_BLOCK >> 2) + 1] = B_BASE;
        dut.dmem_inst.memory[(ARG_BLOCK >> 2) + 2] = 32'hDEADBEEF;  // reserved
        for (int i = 0; i < n; i++) begin
            dut.dmem_inst.memory[(A_BASE >> 2) + i] = a_val(i);
            dut.dmem_inst.memory[(B_BASE >> 2) + i] = b_val(i);
        end
    endtask

    // Run until the program has produced the DOTACC writebacks it should, then
    // stop. A fixed cycle budget cannot serve variants whose latency differs by
    // more than 3x: too short and the result is not ready, too long and the PC
    // runs off the end of the 256-word instruction memory, wraps to zero and
    // executes the program a second time, which shows up as extra launches.
    //
    // The timeout is the guard that keeps this a real test: if the expected
    // writebacks never arrive the task returns anyway and the checks fail.
    localparam int RUN_TIMEOUT = 2000;

    task automatic run_until(input int want_commits);
        int waited;
        reset = 1;
        launches = 0;
        commits  = 0;
        @(negedge clk);
        @(negedge clk);
        reset = 0;
        waited = 0;
        while (commits < want_commits && waited < RUN_TIMEOUT) begin
            @(posedge clk);
            waited++;
        end
        repeat (8) @(posedge clk);          // let dependent instructions retire
    endtask

    task automatic check(input string name, input int got, input int want);
        checks++;
        if (got !== want) begin
            $display("FAIL %-46s got %0d want %0d", name, got, want);
            errors++;
        end else begin
            $display("ok   %-46s %0d", name, got);
        end
    endtask

    function automatic int reg_of(input int r);
        return $signed(dut.regfile_inst.registers[r]);
    endfunction

    initial begin
        // ---- 1. DOTACC with n=8 ----------------------------------------
        $display("--- n=8, expect 240 ---");
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = NOP;
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("x10 = dot product", reg_of(10), 240);
        check("exactly one launch", launches, 1);
        check("exactly one writeback", commits, 1);
        check("port A idle during run", port_a_during_run, 0);
        check("no argument fault", dut.accel_arg_fault, 0);

        // ---- 2. several element counts, including zero ------------------
        $display("--- element counts ---");
        for (int ni = 0; ni < 5; ni++) begin
            automatic int n = (ni == 0) ? 0 : (ni == 1) ? 1 :
                              (ni == 2) ? 2 : (ni == 3) ? 3 : 16;
            init_memory(n == 0 ? 8 : n);
            dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
            dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, n);
            dut.imem_inst.memory[2] = NOP;
            dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
            run_until(1);
            check($sformatf("n=%0d result", n), reg_of(10), expected_dot(n));
            check($sformatf("n=%0d writebacks", n), commits, 1);
            // A zero-length request must not start the accelerator at all.
            if (n == 0)
                check("n=0 did not launch", launches, 0);
            else
                check($sformatf("n=%0d launches", n), launches, 1);
        end

        // ---- 3. forwarding into rs1 and rs2 ----------------------------
        // Both operands are produced by the two instructions immediately
        // before DOTACC, so they are only correct if EX forwarding is used.
        $display("--- forwarding into rs1 and rs2 ---");
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd3, 5'd0, ARG_BLOCK - 4);
        dut.imem_inst.memory[1] = enc_addi(5'd4, 5'd0, 4);
        dut.imem_inst.memory[2] = enc_addi(5'd1, 5'd3, 4);   // rs1, forwarded
        dut.imem_inst.memory[3] = enc_addi(5'd2, 5'd4, 4);   // rs2, forwarded
        dut.imem_inst.memory[4] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("forwarded operands give 240", reg_of(10), 240);
        check("forwarding case launched once", launches, 1);

        // Forwarding from a load, which must stall in ID first.
        init_memory(8);
        dut.dmem_inst.memory['h30 >> 2] = ARG_BLOCK;
        dut.imem_inst.memory[0] = enc_addi(5'd5, 5'd0, 'h30);
        dut.imem_inst.memory[1] = enc_lw  (5'd1, 5'd5, 0);   // rs1 from memory
        dut.imem_inst.memory[2] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("rs1 forwarded from a load", reg_of(10), 240);

        // ---- 4. store immediately before DOTACC ------------------------
        // The store rewrites the argument block's A pointer one instruction
        // before DOTACC, so the controller must see the new value.
        $display("--- store immediately before DOTACC ---");
        init_memory(8);
        dut.dmem_inst.memory[ARG_BLOCK >> 2] = 32'hBAD;      // wrong on purpose
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = enc_addi(5'd6, 5'd0, A_BASE);
        dut.imem_inst.memory[3] = enc_sw  (5'd6, 5'd1, 0);   // fix A pointer
        dut.imem_inst.memory[4] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("store before DOTACC is visible", reg_of(10), 240);

        // A store to an operand element, also immediately before.
        init_memory(8);
        dut.dmem_inst.memory[A_BASE >> 2] = 32'd0;           // a[0] wrong
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = enc_addi(5'd6, 5'd0, 2);
        dut.imem_inst.memory[3] = enc_addi(5'd7, 5'd0, A_BASE);
        dut.imem_inst.memory[4] = enc_sw  (5'd6, 5'd7, 0);   // a[0] = 2
        dut.imem_inst.memory[5] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("store to a[0] before DOTACC visible", reg_of(10), 240);

        // ---- 5. dependent instruction immediately after DOTACC ---------
        $display("--- dependent instruction after DOTACC ---");
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = NOP;
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
        dut.imem_inst.memory[4] = enc_addi(5'd11, 5'd10, 1);  // reads rd
        run_until(1);
        check("DOTACC result still 240", reg_of(10), 240);
        check("dependent instruction saw it", reg_of(11), 241);

        // ---- 6. back-to-back DOTACC ------------------------------------
        $display("--- back-to-back DOTACC ---");
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = enc_addi(5'd3, 5'd0, 3);
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
        dut.imem_inst.memory[4] = enc_dotacc(5'd12, 5'd1, 5'd3);
        run_until(2);
        check("first DOTACC result", reg_of(10), 240);
        check("second DOTACC result", reg_of(12), expected_dot(3));
        check("two launches", launches, 2);
        check("two writebacks", commits, 2);

        // ---- 7. branch over a DOTACC, then restart ---------------------
        // The branch is taken, so the DOTACC in its shadow must never launch.
        // A second DOTACC after the target proves the pipeline restarts.
        $display("--- branch flush and restart ---");
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = enc_addi(5'd8, 5'd0, 1);
        dut.imem_inst.memory[3] = enc_bne (5'd8, 5'd0, 13'd12);   // taken, to 6
        dut.imem_inst.memory[4] = enc_dotacc(5'd13, 5'd1, 5'd2);  // flushed
        dut.imem_inst.memory[5] = enc_addi(5'd14, 5'd0, 99);      // flushed
        dut.imem_inst.memory[6] = enc_dotacc(5'd10, 5'd1, 5'd2);  // runs
        run_until(1);
        check("flushed DOTACC did not write", reg_of(13), 0);
        check("flushed ADDI did not write", reg_of(14), 0);
        check("DOTACC after branch target ran", reg_of(10), 240);
        check("only the surviving DOTACC launched", launches, 1);
        check("only one writeback", commits, 1);

        // Branch not taken, with a DOTACC immediately after it.
        init_memory(8);
        dut.imem_inst.memory[0] = enc_addi(5'd1, 5'd0, ARG_BLOCK);
        dut.imem_inst.memory[1] = enc_addi(5'd2, 5'd0, 8);
        dut.imem_inst.memory[2] = enc_bne (5'd0, 5'd0, 13'd12);   // not taken
        dut.imem_inst.memory[3] = enc_dotacc(5'd10, 5'd1, 5'd2);
        run_until(1);
        check("DOTACC after untaken branch", reg_of(10), 240);
        check("one launch after untaken branch", launches, 1);

        check("no store pending at any argument read", store_pending_at_arg, 0);

        $display("----");
        $display("checks: %0d   errors: %0d", checks, errors);
        if (errors != 0)
            $fatal(1, "FAIL tb_cpu_dotacc: %0d error(s)", errors);
        $display("CPU DOTACC EX-STAGE INTEGRATION: ALL PASS");
        $finish;
    end

endmodule
