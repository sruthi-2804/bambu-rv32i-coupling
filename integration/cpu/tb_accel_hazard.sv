
`timescale 1ns/1ps

module tb_accel_hazard;

    logic clk = 0;
    logic reset = 1;

    always #5 clk = ~clk;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset)
    );

    integer tests = 0;
    integer errors = 0;

    task automatic check_hazard(
        input string test_name,
        input logic expected
    );
        begin
            #1;
            tests = tests + 1;

            if (dut.load_use_hazard !== expected) begin
                errors = errors + 1;
                $display("FAIL: %s", test_name);
                $display("  Expected=%b Actual=%b",
                         expected, dut.load_use_hazard);
            end
            else begin
                $display("PASS: %s", test_name);
            end
        end
    endtask

    initial begin
        // Keep the CPU clock stopped while testing
        // combinational hazard detection.
        #1;

        force dut.if_id_valid = 1'b1;
        force dut.id_ex_valid = 1'b1;
        force dut.id_ex_mem_read = 1'b1;

        // TEST 1:
        // Load writes x11.
        // Custom instruction reads x11 through rs1.
        force dut.id_ex_rd = 5'd11;
        force dut.if_id_instruction =
            {7'b0000000, 5'd12, 5'd11,
             3'b000, 5'd10, 7'b0001011};

        check_hazard("Custom instruction depends on rs1", 1'b1);

        // TEST 2:
        // Load writes x12.
        // Custom instruction reads x12 through rs2.
        force dut.id_ex_rd = 5'd12;

        check_hazard("Custom instruction depends on rs2", 1'b1);

        // TEST 3:
        // Load writes x13, but custom instruction
        // reads only x11 and x12.
        force dut.id_ex_rd = 5'd13;

        check_hazard("Independent registers", 1'b0);

        // TEST 4:
        // Invalid custom funct3.
        force dut.id_ex_rd = 5'd11;
        force dut.if_id_instruction =
            {7'b0000000, 5'd12, 5'd11,
             3'b001, 5'd10, 7'b0001011};

        check_hazard("Invalid custom funct3", 1'b0);

        // TEST 5:
        // Invalid custom funct7.
        force dut.if_id_instruction =
            {7'b0000001, 5'd12, 5'd11,
             3'b000, 5'd10, 7'b0001011};

        check_hazard("Invalid custom funct7", 1'b0);

        // TEST 6:
        // x0 must never trigger a load-use hazard.
        force dut.id_ex_rd = 5'd0;
        force dut.if_id_instruction =
            {7'b0000000, 5'd12, 5'd0,
             3'b000, 5'd10, 7'b0001011};

        check_hazard("No hazard for x0", 1'b0);

        // TEST 7:
        // Older instruction is not a load.
        force dut.id_ex_rd = 5'd11;
        force dut.id_ex_mem_read = 1'b0;
        force dut.if_id_instruction =
            {7'b0000000, 5'd12, 5'd11,
             3'b000, 5'd10, 7'b0001011};

        check_hazard("Older instruction is not a load", 1'b0);

        // TEST 8:
        // Invalid instruction in IF/ID.
        force dut.id_ex_mem_read = 1'b1;
        force dut.if_id_valid = 1'b0;

        check_hazard("IF/ID instruction not valid", 1'b0);

        $display("--------------------------------");
        $display("Tests run: %0d", tests);
        $display("Errors:    %0d", errors);

        if (errors == 0)
            $display("HAZARD TEST: ALL PASS");
        else
            $fatal(1, "HAZARD TEST FAILED");

        $finish;
    end

endmodule
