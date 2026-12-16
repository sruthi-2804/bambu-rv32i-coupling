`timescale 1ns/1ps

// Unit test for the EX-stage DOTACC controller, with no pipeline attached.
// Covers the sequencing, the argument fetch addresses, and the two properties
// that matter most for architectural correctness: exactly one accelerator
// launch and exactly one register writeback per DOTACC.

// The check tasks take 32-bit arguments and are called with 1- and 3-bit
// signals throughout; the expansion is intended.
/* verilator lint_off WIDTHEXPAND */

module tb_accel_ex_controller;

    localparam int DMEM_BYTES = 1024;

    logic clk = 0;
    logic reset = 1;

    logic        custom_valid = 0;
    logic [4:0]  custom_rd    = 5'd0;
    logic [31:0] arg_ptr      = 32'd0;
    logic [31:0] elem_count   = 32'd0;
    logic        older_mem_busy = 0;
    logic        older_wb_busy  = 0;
    logic        accel_done   = 0;
    logic [31:0] accel_result = 32'd0;

    wire        arg_read;
    wire [31:0] arg_addr;
    logic [31:0] arg_rdata;
    wire        accel_start;
    wire [31:0] accel_a_base, accel_b_base, accel_n;
    wire        cpu_hold, ex_bubble;
    wire        commit_valid;
    wire [4:0]  commit_rd;
    wire [31:0] commit_data;
    wire        arg_fault;
    wire [2:0]  state_debug;

    always #5 clk = ~clk;

    accel_ex_controller #(.DMEM_BYTES(DMEM_BYTES)) dut (
        .clk(clk), .reset(reset),
        .custom_valid(custom_valid), .custom_rd(custom_rd),
        .arg_ptr(arg_ptr), .elem_count(elem_count),
        .older_mem_busy(older_mem_busy), .older_wb_busy(older_wb_busy),
        .arg_read(arg_read), .arg_addr(arg_addr), .arg_rdata(arg_rdata),
        .accel_start(accel_start),
        .accel_a_base(accel_a_base), .accel_b_base(accel_b_base),
        .accel_n(accel_n),
        .accel_done(accel_done), .accel_result(accel_result),
        .cpu_hold(cpu_hold), .ex_bubble(ex_bubble),
        .commit_valid(commit_valid), .commit_rd(commit_rd),
        .commit_data(commit_data),
        .arg_fault(arg_fault), .state_debug(state_debug)
    );

    // Combinational argument memory, matching the CPU port A read timing.
    localparam logic [31:0] ARG_BLOCK = 32'h0000_0010;
    localparam logic [31:0] A_BASE    = 32'h0000_0100;
    localparam logic [31:0] B_BASE    = 32'h0000_0200;

    always_comb begin
        case (arg_addr)
            ARG_BLOCK + 0: arg_rdata = A_BASE;
            ARG_BLOCK + 4: arg_rdata = B_BASE;
            ARG_BLOCK + 8: arg_rdata = 32'hDEAD_BEEF;   // reserved, must not be read
            default:       arg_rdata = 32'hBAD0_BAD0;
        endcase
    end

    int errors = 0;
    int starts = 0;
    int commits = 0;
    int reserved_reads = 0;

    always_ff @(posedge clk) begin
        if (!reset) begin
            if (accel_start)  starts  <= starts + 1;
            if (commit_valid) commits <= commits + 1;
            if (arg_read && arg_addr == ARG_BLOCK + 8)
                reserved_reads <= reserved_reads + 1;
        end
    end

    task automatic check(input string name, input int got, input int want);
        if (got !== want) begin
            $display("FAIL %-44s got %0d want %0d", name, got, want);
            errors++;
        end else begin
            $display("ok   %-44s %0d", name, got);
        end
    endtask

    task automatic check_state(input string name, input logic [2:0] want);
        if (state_debug !== want) begin
            $display("FAIL %-44s state %0d want %0d", name, state_debug, want);
            errors++;
        end else begin
            $display("ok   %-44s state %0d", name, state_debug);
        end
    endtask

    // Drive one DOTACC and run it to completion.
    task automatic run_dotacc(input logic [31:0] ptr,
                              input logic [31:0] n,
                              input logic [4:0]  rd,
                              input logic [31:0] result,
                              input int          accel_latency);
        @(negedge clk);
        custom_valid = 1;
        arg_ptr      = ptr;
        elem_count   = n;
        custom_rd    = rd;
        accel_result = result;

        // Wait for the controller to reach either LAUNCH or COMMIT.
        fork
            begin
                wait (state_debug == 3'd4 || state_debug == 3'd6);
            end
            begin
                repeat (50) @(posedge clk);
                $display("FAIL run_dotacc timed out");
                errors++;
            end
        join_any
        disable fork;

        if (state_debug == 3'd4) begin
            repeat (accel_latency) @(negedge clk);
            accel_done = 1;
            @(negedge clk);
            accel_done = 0;
        end

        wait (state_debug == 3'd0);
        @(negedge clk);
        custom_valid = 0;
    endtask

    initial begin
        repeat (2) @(negedge clk);
        check_state("reset state is IDLE", 3'd0);
        check("no hold out of reset", cpu_hold, 0);
        reset = 0;

        // ---- normal DOTACC, with an older store still in EX/MEM ----
        $display("--- normal DOTACC, older store draining ---");
        older_mem_busy = 1;
        @(negedge clk);
        custom_valid = 1;
        arg_ptr      = ARG_BLOCK;
        elem_count   = 32'd8;
        custom_rd    = 5'd12;
        accel_result = 32'd240;

        #1;
        check("hold asserted on detect", cpu_hold, 1);
        check("ex bubble asserted on detect", ex_bubble, 1);
        check("no launch on detect", accel_start, 0);

        @(posedge clk); #1;
        check_state("entered DRAIN", 3'd1);
        check("still draining while store pending", state_debug, 3'd1);

        // The store commits; the drain must release on the next edge.
        @(negedge clk);
        older_mem_busy = 0;
        @(posedge clk); #1;
        check_state("drain released into ARG0", 3'd2);
        check("ARG0 reads [rs1]", arg_addr, ARG_BLOCK);
        check("arg_read asserted", arg_read, 1);

        @(posedge clk); #1;
        check_state("entered ARG1", 3'd3);
        check("ARG1 reads [rs1+4]", arg_addr, ARG_BLOCK + 4);
        check("A base latched", accel_a_base, A_BASE);

        @(posedge clk); #1;
        check_state("entered LAUNCH", 3'd4);
        check("B base latched", accel_b_base, B_BASE);
        check("element count presented", accel_n, 32'd8);
        check("start asserted", accel_start, 1);
        check("CPU still held at launch", cpu_hold, 1);

        @(posedge clk); #1;
        check_state("entered WAIT", 3'd5);
        check("start is a single cycle", accel_start, 0);

        repeat (5) @(negedge clk);
        check("still held during accelerator run", cpu_hold, 1);
        check("no commit during run", commit_valid, 0);

        accel_done = 1;
        @(posedge clk); #1;
        accel_done = 0;
        check_state("entered COMMIT", 3'd6);
        check("commit asserted", commit_valid, 1);
        check("commit target register", commit_rd, 5'd12);
        check("commit data is accelerator result", commit_data, 32'd240);
        check("hold released at commit", cpu_hold, 0);
        check("bubble held at commit", ex_bubble, 1);

        @(posedge clk); #1;
        @(negedge clk);
        custom_valid = 0;
        @(negedge clk);
        check_state("back to IDLE", 3'd0);

        check("exactly one launch", starts, 1);
        check("exactly one writeback", commits, 1);
        check("reserved word never read", reserved_reads, 0);
        check("no fault on a good request", arg_fault, 0);

        // ---- back-to-back DOTACC must launch again ----
        $display("--- back-to-back DOTACC ---");
        run_dotacc(ARG_BLOCK, 32'd8, 5'd13, 32'd240, 3);
        check("second launch happened", starts, 2);
        check("second writeback happened", commits, 2);

        // ---- zero length: no launch, result zero ----
        $display("--- zero element count ---");
        run_dotacc(ARG_BLOCK, 32'd0, 5'd14, 32'hFFFF_FFFF, 0);
        check("zero length did not launch", starts, 2);
        check("zero length still wrote back", commits, 3);
        check("zero length result is zero", commit_data, 32'd0);

        // ---- misaligned pointer: no launch, fault raised ----
        $display("--- misaligned argument pointer ---");
        run_dotacc(ARG_BLOCK + 1, 32'd8, 5'd15, 32'd240, 0);
        check("misaligned pointer did not launch", starts, 2);
        check("misaligned pointer wrote back", commits, 4);
        check("fault raised", arg_fault, 1);

        $display("----");
        if (errors != 0)
            $fatal(1, "FAIL tb_accel_ex_controller: %0d error(s)", errors);
        $display("PASS tb_accel_ex_controller");
        $finish;
    end

endmodule
