
`timescale 1ns/1ps

module tb_control_unit_accel;

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    wire jalr, reg_write, alu_src;
    wire mem_read, mem_write, branch, jump;
    wire [2:0] imm_sel;
    wire mem_to_reg;
    wire [1:0] mem_size;
    wire load_unsigned;
    wire [3:0] alu_control;
    wire [1:0] alu_a_sel;
    wire accel_instr;

    integer tests = 0;
    integer errors = 0;

    control_unit dut (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .jalr(jalr),
        .reg_write(reg_write),
        .alu_src(alu_src),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .branch(branch),
        .jump(jump),
        .imm_sel(imm_sel),
        .mem_to_reg(mem_to_reg),
        .mem_size(mem_size),
        .load_unsigned(load_unsigned),
        .alu_control(alu_control),
        .alu_a_sel(alu_a_sel),
        .accel_instr(accel_instr)
    );

    task automatic check(
        input string name,
        input logic [6:0] op,
        input logic [2:0] f3,
        input logic [6:0] f7,
        input logic expected_accel,
        input logic expected_reg_write,
        input logic expected_mem_read,
        input logic expected_mem_write,
        input logic [3:0] expected_alu
    );
        begin
            opcode = op;
            funct3 = f3;
            funct7 = f7;
            #1;

            tests = tests + 1;

            if (accel_instr !== expected_accel ||
                reg_write !== expected_reg_write ||
                mem_read !== expected_mem_read ||
                mem_write !== expected_mem_write ||
                alu_control !== expected_alu ||
                (expected_accel && (branch !== 1'b0 ||
                                    jump !== 1'b0 ||
                                    jalr !== 1'b0))) begin

                errors = errors + 1;
                $display("FAIL: %s", name);
                $display("  accel=%b regwrite=%b memread=%b memwrite=%b alu=%b",
                         accel_instr, reg_write, mem_read,
                         mem_write, alu_control);
            end else begin
                $display("PASS: %s", name);
            end
        end
    endtask

    initial begin
        opcode = 0;
        funct3 = 0;
        funct7 = 0;
        #1;

        // Valid custom-0 dot-product instruction
        check("Valid accelerator instruction",
              7'b0001011, 3'b000, 7'b0000000,
              1, 0, 0, 0, 4'b0000);

        // Invalid custom instruction encodings
        check("Invalid custom funct3",
              7'b0001011, 3'b001, 7'b0000000,
              0, 0, 0, 0, 4'b0000);

        check("Invalid custom funct7",
              7'b0001011, 3'b000, 7'b0000001,
              0, 0, 0, 0, 4'b0000);

        // Existing RV32I instructions
        check("ADD",
              7'b0110011, 3'b000, 7'b0000000,
              0, 1, 0, 0, 4'b0000);

        check("SUB",
              7'b0110011, 3'b000, 7'b0100000,
              0, 1, 0, 0, 4'b0001);

        check("ADDI",
              7'b0010011, 3'b000, 7'b0000000,
              0, 1, 0, 0, 4'b0000);

        check("LW",
              7'b0000011, 3'b010, 7'b0000000,
              0, 1, 1, 0, 4'b0000);

        check("SW",
              7'b0100011, 3'b010, 7'b0000000,
              0, 0, 0, 1, 4'b0000);

        $display("---------------------------------");
        $display("Tests run: %0d", tests);
        $display("Errors:    %0d", errors);

        if (errors == 0)
            $display("DECODER TEST: ALL PASS");
        else
            $fatal(1, "DECODER TEST FAILED");

        $finish;
    end

endmodule
