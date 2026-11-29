
`timescale 1ns/1ps

module tb_accel_blocking_controller;

    logic clk = 0;
    logic reset = 0;

    always #5 clk = ~clk;

    logic        custom_valid = 0;
    logic [4:0]  custom_rd = 0;
    logic        older_busy = 0;
    logic        accel_done = 0;
    logic [31:0] accel_result = 0;

    wire        cpu_hold;
    wire        cpu_bubble;
    wire        accel_start;
    wire        commit_valid;
    wire [4:0]  commit_rd;
    wire [31:0] commit_data;
    wire [2:0]  state_debug;

    localparam [2:0]
        IDLE   = 3'd0,
        DRAIN  = 3'd1,
        LAUNCH = 3'd2,
        WAIT_S = 3'd3,
        COMMIT = 3'd4;

    integer checks = 0;
    integer errors = 0;
    integer launches = 0;
    integer commits = 0;

    // Design Under Test
    accel_blocking_controller dut (
        .clk(clk),
        .reset(reset),
        .custom_valid(custom_valid),
        .custom_rd(custom_rd),
        .older_busy(older_busy),
        .accel_done(accel_done),
        .accel_result(accel_result),
        .cpu_hold(cpu_hold),
        .cpu_bubble(cpu_bubble),
        .accel_start(accel_start),
        .commit_valid(commit_valid),
        .commit_rd(commit_rd),
        .commit_data(commit_data),
        .state_debug(state_debug)
    );

    // Count actual launches and commits.
    always @(posedge clk) begin
        if (!reset) begin
            if (accel_start)
                launches = launches + 1;

            if (commit_valid)
                commits = commits + 1;
        end
    end

    // Check FSM state and control outputs.
    task automatic check_controls(
        input string name,
        input logic [2:0] exp_state,
        input logic exp_hold,
        input logic exp_bubble,
        input logic exp_start,
        input logic exp_commit
    );
        begin
            #1;
            checks = checks + 1;

            if (state_debug !== exp_state ||
                cpu_hold !== exp_hold ||
                cpu_bubble !== exp_bubble ||
                accel_start !== exp_start ||
                commit_valid !== exp_commit) begin

                errors = errors + 1;
                $display("FAIL: %s", name);
                $display(" State=%0d Hold=%b Bubble=%b Start=%b Commit=%b",
                    state_debug, cpu_hold, cpu_bubble,
                    accel_start, commit_valid);
            end
            else
                $display("PASS: %s", name);
        end
    endtask

    // Check saved destination and result.
    task automatic check_result(
        input string name,
        input logic [4:0] exp_rd,
        input logic [31:0] exp_data
    );
        begin
            checks = checks + 1;

            if (commit_rd !== exp_rd ||
                commit_data !== exp_data) begin
                errors = errors + 1;
                $display("FAIL: %s", name);
                $display(" RD=%0d Data=%0d",
                    commit_rd, commit_data);
            end
            else
                $display("PASS: %s", name);
        end
    endtask

    initial begin
        $dumpfile("blocking_controller.vcd");
        $dumpvars(0, tb_accel_blocking_controller);

        // TEST 1: Reset
        #1;
        reset = 1;
        check_controls("Reset -> IDLE",
                       IDLE, 0, 0, 0, 0);

        @(negedge clk);
        reset = 0;
        check_controls("Idle without request",
                       IDLE, 0, 0, 0, 0);

        // TEST 2: Detect custom instruction
        @(negedge clk);
        custom_valid = 1;
        custom_rd = 5'd10;
        older_busy = 1;

        check_controls("Request holds CPU",
                       IDLE, 1, 1, 0, 0);

        @(posedge clk);
        check_controls("Entered DRAIN",
                       DRAIN, 1, 1, 0, 0);

        // TEST 3: Older instructions still running
        repeat (3) begin
            @(posedge clk);
            check_controls("Drain older instructions",
                           DRAIN, 1, 1, 0, 0);
        end

        // Older instructions finish
        @(negedge clk);
        older_busy = 0;

        @(posedge clk);
        check_controls("Entered LAUNCH",
                       LAUNCH, 1, 1, 1, 0);

        // TEST 4: Start pulse lasts one cycle
        @(posedge clk);
        check_controls("Entered WAIT",
                       WAIT_S, 1, 1, 0, 0);

        repeat (3) begin
            @(posedge clk);
            check_controls("Waiting for accelerator",
                           WAIT_S, 1, 1, 0, 0);
        end

        // TEST 5: Accelerator completes
        @(negedge clk);
        accel_result = 32'd240;
        accel_done = 1;

        @(posedge clk);
        check_controls("Entered COMMIT",
                       COMMIT, 0, 1, 0, 1);

        check_result("Result 240 for x10",
                     5'd10, 32'd240);

        // CPU consumes the completed instruction.
        @(posedge clk);
        custom_valid <= 0;
        accel_done <= 0;

        check_controls("Back to IDLE",
                       IDLE, 0, 0, 0, 0);

        repeat (2) @(posedge clk);
        #1;

        checks = checks + 1;

        if (launches !== 1 || commits !== 1) begin
            errors = errors + 1;
            $display("FAIL: Duplicate execution");
        end
        else
            $display("PASS: One launch, one commit");

        // TEST 6: Reset during execution
        @(negedge clk);
        custom_valid = 1;
        custom_rd = 5'd5;
        older_busy = 0;

        @(posedge clk);
        check_controls("Second DRAIN",
                       DRAIN, 1, 1, 0, 0);

        @(posedge clk);
        check_controls("Second LAUNCH",
                       LAUNCH, 1, 1, 1, 0);

        @(posedge clk);
        check_controls("Second WAIT",
                       WAIT_S, 1, 1, 0, 0);

        @(negedge clk);
        reset = 1;
        custom_valid = 0;

        check_controls("Reset aborts operation",
                       IDLE, 0, 0, 0, 0);

        @(negedge clk);
        reset = 0;

        // TEST 7: New operation after reset
        @(negedge clk);
        custom_valid = 1;
        custom_rd = 5'd7;

        @(posedge clk);
        check_controls("Third DRAIN",
                       DRAIN, 1, 1, 0, 0);

        @(posedge clk);
        check_controls("Third LAUNCH",
                       LAUNCH, 1, 1, 1, 0);

        @(posedge clk);
        check_controls("Third WAIT",
                       WAIT_S, 1, 1, 0, 0);

        @(negedge clk);
        accel_result = 32'd99;
        accel_done = 1;

        @(posedge clk);
        check_controls("Third COMMIT",
                       COMMIT, 0, 1, 0, 1);

        check_result("Result 99 for x7",
                     5'd7, 32'd99);

        @(posedge clk);
        custom_valid <= 0;
        accel_done <= 0;

        check_controls("Final IDLE",
                       IDLE, 0, 0, 0, 0);

        checks = checks + 1;

        if (launches !== 3 || commits !== 2) begin
            errors = errors + 1;
            $display("FAIL: Transaction counts");
            $display("Launches=%0d Commits=%0d",
                     launches, commits);
        end
        else
            $display("PASS: Transaction counts correct");

        $display("--------------------------------");
        $display("Checks:   %0d", checks);
        $display("Errors:   %0d", errors);
        $display("Launches: %0d", launches);
        $display("Commits:  %0d", commits);

        if (errors == 0)
            $display("BLOCKING CONTROLLER: ALL PASS");
        else
            $fatal(1, "BLOCKING CONTROLLER FAILED");

        $finish;
    end

endmodule
