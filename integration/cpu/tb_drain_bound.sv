`timescale 1ns/1ps

// Measures how long S_DRAIN actually lasts in the V1 design.
//
// The controller does not hardcode a drain length; it waits for older_busy.
// In riscv_cpu.sv line 328 that signal is
//     older_busy = id_ex_valid || ex_mem_valid || mem_wb_valid
// so the bound comes from the three pipeline registers downstream of ID, not
// from the FSM. This testbench models those three valid bits exactly as the
// pipeline updates them while cpu_hold and cpu_bubble are asserted:
//   id_ex_valid  <= 0        (riscv_cpu.sv:435-437, bubble path)
//   ex_mem_valid <= id_ex_valid
//   mem_wb_valid <= ex_mem_valid
// and starts from a full pipeline, which is the worst case.
//
// Read-only: instantiates the unmodified accel_blocking_controller.

module tb_drain_bound;

    logic clk = 0;
    logic reset = 1;
    logic custom_valid = 0;

    always #5 clk = ~clk;

    logic id_ex_valid  = 1;
    logic ex_mem_valid = 1;
    logic mem_wb_valid = 1;

    wire older_busy = id_ex_valid || ex_mem_valid || mem_wb_valid;

    wire        cpu_hold, cpu_bubble, accel_start, commit_valid;
    wire [2:0]  state_debug;
    wire [4:0]  commit_rd;
    wire [31:0] commit_data;

    accel_blocking_controller dut (
        .clk         (clk),
        .reset       (reset),
        .custom_valid(custom_valid),
        .custom_rd   (5'd10),
        .older_busy  (older_busy),
        .accel_done  (1'b0),
        .accel_result(32'd0),
        .cpu_hold    (cpu_hold),
        .cpu_bubble  (cpu_bubble),
        .accel_start (accel_start),
        .commit_valid(commit_valid),
        .commit_rd   (commit_rd),
        .commit_data (commit_data),
        .state_debug (state_debug)
    );

    // The pipeline shifts its valid bits while the bubble is asserted. Older
    // instructions keep advancing; only the ID/EX input is killed.
    always_ff @(posedge clk) begin
        if (!reset) begin
            id_ex_valid  <= cpu_bubble ? 1'b0 : 1'b1;
            ex_mem_valid <= id_ex_valid;
            mem_wb_valid <= ex_mem_valid;
        end
    end

    string name [0:4] = '{"IDLE", "DRAIN", "LAUNCH", "WAIT", "COMMIT"};

    int drain_cycles = 0;
    int t = 0;

    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        @(negedge clk);
        custom_valid = 1;

        $display(" t  state   older_busy  id_ex ex_mem mem_wb  start");
        repeat (8) begin
            @(posedge clk);
            #1;
            $display("%2d  %-7s %b           %b     %b      %b       %b",
                     t, name[state_debug], older_busy,
                     id_ex_valid, ex_mem_valid, mem_wb_valid, accel_start);
            if (state_debug == 3'd1) drain_cycles++;
            if (state_debug == 3'd2) begin
                $display("----");
                $display("S_DRAIN lasted %0d cycles from a full pipeline", drain_cycles);
                if (drain_cycles != 3)
                    $fatal(1, "FAIL expected 3, measured %0d", drain_cycles);
                $display("PASS drain bound is 3 cycles");
                $finish;
            end
            t++;
        end
        $fatal(1, "FAIL never reached S_LAUNCH");
    end

endmodule
