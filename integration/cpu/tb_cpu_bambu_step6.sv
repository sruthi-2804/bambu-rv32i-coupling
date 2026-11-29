`timescale 1ns/1ps
// CPU and accelerator corner-case tests.
module tb_cpu_bambu_step6;
  logic clk = 1'b0;
  logic reset = 1'b1;
  always #5 clk = ~clk;
  riscv_cpu dut(.clk(clk), .reset(reset));

  integer checks = 0, errors = 0;
  integer launches = 0, commits = 0, reads = 0, holds = 0;
  integer spad_writes = 0, collisions = 0, port_conflicts = 0, bad_holds = 0;
  integer i, ip, cycles, scenario;
  reg [31:0] prev_pc;
  reg prev_hold = 0;
  reg reached;

  function automatic [31:0] addi(input [4:0] rd, rs1, input [11:0] imm);
    addi = {imm,rs1,3'b000,rd,7'b0010011};
  endfunction
  function automatic [31:0] sw(input [4:0] rs2, rs1, input [11:0] imm);
    sw = {imm[11:5],rs2,rs1,3'b010,imm[4:0],7'b0100011};
  endfunction
  function automatic [31:0] lw(input [4:0] rd, rs1, input [11:0] imm);
    lw = {imm,rs1,3'b010,rd,7'b0000011};
  endfunction
  function automatic [31:0] dotacc(input [4:0] rd, rs1, rs2);
    dotacc = {7'b0000000,rs2,rs1,3'b000,rd,7'b0001011};
  endfunction
  function automatic [31:0] beq(input [4:0] rs1, rs2, input [12:0] offset);
    beq = {offset[12],offset[10:5],rs2,rs1,3'b000,offset[4:1],offset[11],7'b1100011};
  endfunction

  task automatic assert_eq(input [255:0] label_text, input [31:0] actual, expected);
    begin
      checks = checks + 1;
      if (actual !== expected) begin
        errors = errors + 1;
        $display("FAIL [%0d] %0s expected=%0d (0x%08h) actual=%0d (0x%08h)",
                 scenario,label_text,expected,expected,actual,actual);
      end else $display("PASS [%0d] %0s = %0d",scenario,label_text,actual);
    end
  endtask

  always @(posedge clk) begin
    if (!reset) begin
      if (dut.accel_start) launches = launches + 1;
      if (dut.accel_commit_valid) commits = commits + 1;
      if (dut.bambu_mem_oe === 2'b11) reads = reads + 1;
      if (dut.accel_cpu_hold) holds = holds + 1;
      if (dut.scratchpad_cpu_write_enable) spad_writes = spad_writes + 1;
      if (dut.scratchpad_cpu_write_enable && dut.bambu_mem_oe != 2'b00)
        collisions = collisions + 1;
      if (dut.accel_commit_valid && dut.mem_wb_valid && dut.mem_wb_reg_write)
        port_conflicts = port_conflicts + 1;
      if (prev_hold && dut.pc_value !== prev_pc && !dut.control_flush)
        bad_holds = bad_holds + 1;
      prev_pc <= dut.pc_value;
      prev_hold <= dut.accel_cpu_hold;
    end else begin
      prev_hold <= 0;
      prev_pc <= 0;
    end
  end

  // Call with reset asserted, after instruction memory initializes.
  task automatic clear_program;
    begin
      for (integer j=0; j<256; j=j+1) dut.imem_inst.memory[j] = 32'h00000013;
      ip = 0;
    end
  endtask
  task automatic emit(input [31:0] insn);
    begin
      dut.imem_inst.memory[ip] = insn;
      ip = ip + 1;
    end
  endtask
  task automatic init_arrays;
    begin
      emit(addi(5'd1,5'd0,12'd64));
      emit(addi(5'd2,5'd0,12'd96));
      emit(32'h00000013);
      emit(32'h00000013);
      for (integer j=0; j<8; j=j+1) begin
        emit(addi(5'd3,5'd0,j+1));
        emit(sw(5'd3,5'd1,4*j));
        emit(addi(5'd4,5'd0,j+2));
        emit(sw(5'd4,5'd2,4*j));
      end
    end
  endtask
  task automatic sentinel;
    begin
      emit(addi(5'd31,5'd0,12'd1));
    end
  endtask
  task automatic restart_counters;
    begin
      launches = 0; commits = 0; reads = 0; holds = 0;
      spad_writes = 0; collisions = 0; port_conflicts = 0;
      bad_holds = 0; prev_hold = 0; prev_pc = 0;
    end
  endtask
  task automatic start_program;
    begin
      restart_counters();
      repeat (2) @(negedge clk);
      reset = 0;
    end
  endtask
  task automatic await_sentinel;
    begin
      reached = 0;
      cycles = 0;
      while (!reached && cycles<400) begin
        @(negedge clk);
        cycles = cycles + 1;
        if (dut.mem_wb_valid && dut.mem_wb_reg_write &&
            dut.mem_wb_rd == 5'd31 && dut.write_data == 32'd1)
          reached = 1;
      end
      assert_eq("sentinel reached", {31'b0,reached}, 32'd1);
    end
  endtask
  task automatic check_common(input integer expected_launches);
    begin
      assert_eq("launch count",launches,expected_launches);
      assert_eq("commit count",commits,expected_launches);
      assert_eq("paired read cycles",reads,8*expected_launches);
      assert_eq("scratchpad stores",spad_writes,16);
      assert_eq("CPU/accelerator port collisions",collisions,0);
      assert_eq("writeback conflicts",port_conflicts,0);
      assert_eq("PC hold violations",bad_holds,0);
      for (integer j=0; j<8; j=j+1) begin
        assert_eq("A element",dut.cpu_spad_inst.mem[j],j+1);
        assert_eq("B element",dut.cpu_spad_inst.mem[j+8],j+2);
      end
    end
  endtask
  task automatic assert_reg(input integer r, input [31:0] expected);
    begin
      checks = checks + 1;
      if (dut.regfile_inst.registers[r] !== expected) begin
        errors = errors+1;
        $display("FAIL [%0d] x%0d expected=%0d actual=%0d",scenario,r,expected,
                 dut.regfile_inst.registers[r]);
      end else $display("PASS [%0d] x%0d = %0d",scenario,r,expected);
    end
  endtask

  initial begin
    $dumpfile("cpu_bambu_step6.vcd");
    $dumpvars(0,tb_cpu_bambu_step6);
    #1;

    // Scenario 1: consecutive accelerator instructions; dependent consumer.
    scenario = 1; $display("\n=== Scenario 1: back-to-back DOTACC ===");
    clear_program(); init_arrays();
    emit(dotacc(5'd10,5'd1,5'd2));
    emit(dotacc(5'd11,5'd1,5'd2));
    emit(addi(5'd12,5'd11,12'd5));
    sentinel(); start_program(); await_sentinel();
    check_common(2);
    assert_reg(10,240); assert_reg(11,240); assert_reg(12,245);
    reset = 1;

    // Scenario 2: taken branch must squash wrong-path DOTACC.
    scenario = 2; $display("\n=== Scenario 2: branch flush ===");
    repeat (2) @(negedge clk);
    clear_program(); init_arrays();
    emit(beq(5'd0,5'd0,13'd8)); // skip exactly one instruction
    emit(dotacc(5'd15,5'd1,5'd2)); // wrong path, must never execute
    emit(dotacc(5'd16,5'd1,5'd2)); // target: should execute once
    emit(addi(5'd17,5'd16,12'd1));
    sentinel(); start_program(); await_sentinel();
    check_common(1);
    assert_reg(15,0); assert_reg(16,240); assert_reg(17,241);
    reset = 1;

    // Scenario 3: load-use interlock for operand addresses of DOTACC.
    // Put A/B base addresses into ordinary DMEM, then load them immediately
    // before the custom instruction. One intervening LW is still not enough
    // for the x2 load without interlocking the decode stage.
    scenario = 3; $display("\n=== Scenario 3: LW -> DOTACC dependency ===");
    repeat (2) @(negedge clk);
    clear_program(); init_arrays();
    emit(sw(5'd1,5'd0,12'd128));
    emit(sw(5'd2,5'd0,12'd132));
    emit(lw(5'd5,5'd0,12'd128));
    emit(lw(5'd6,5'd0,12'd132));
    emit(dotacc(5'd18,5'd5,5'd6));
    emit(addi(5'd19,5'd18,12'd7));
    sentinel(); start_program(); await_sentinel();
    check_common(1);
    assert_reg(5,64); assert_reg(6,96);
    assert_reg(18,240); assert_reg(19,247);
    reset = 1;

    // Scenario 4: assert reset while accelerator is running. The in-flight
    // operation must not commit. Then boot a new program to ensure recovery.
    scenario = 4; $display("\n=== Scenario 4: reset abort and recovery ===");
    repeat (2) @(negedge clk);
    clear_program(); init_arrays();
    emit(dotacc(5'd20,5'd1,5'd2));
    sentinel(); start_program();
    cycles = 0;
    while (launches == 0 && cycles<300) begin
      @(negedge clk); cycles=cycles+1;
    end
    assert_eq("accelerator launched before reset",launches,1);
    // Reset early in the WAIT phase, before accelerator done/commit.
    @(negedge clk);
    reset = 1;
    #1;
    assert_eq("no pre-reset commit",commits,0);
    // Replace program while held in reset. The old DOTACC must not reappear.
    repeat (2) @(negedge clk);
    clear_program();
    emit(addi(5'd21,5'd0,12'd17));
    sentinel();
    start_program(); await_sentinel();
    assert_eq("no post-reset stale launch",launches,0);
    assert_eq("no post-reset stale commit",commits,0);
    assert_reg(20,0); assert_reg(21,17);

    $display("\nSTEP 6 directed checks=%0d errors=%0d",checks,errors);
    if (errors == 0) $display("STEP 6 DIRECTED SYSTEM VERIFICATION: ALL PASS");
    else $fatal(1,"STEP 6 DIRECTED SYSTEM VERIFICATION FAILED");
    $finish;
  end
endmodule
