module tb_bambu_scratchpad;

    logic clk = 0;
    logic reset = 1;
    logic start = 0;

    logic cpu_we = 0;
    logic [3:0] cpu_waddr = 0;
    logic [31:0] cpu_wdata = 0;

    wire done;
    wire [31:0] result;
    wire [1:0] debug_oe;
    wire [63:0] debug_addr;

    integer cycle_count = 0;
    integer read_pairs = 0;
    integer start_cycle = 0;
    integer done_cycle = 0;

    bit result_captured = 0;
    logic [31:0] captured_result;

    // 10 ns clock period
    always #5 clk = ~clk;

    // Device under test
    bambu_scratchpad_top dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .cpu_we(cpu_we),
        .cpu_waddr(cpu_waddr),
        .cpu_wdata(cpu_wdata),
        .done(done),
        .result(result),
        .debug_oe(debug_oe),
        .debug_addr(debug_addr)
    );

    // CPU writes one word into scratchpad
    task automatic write_word(
        input logic [3:0] addr,
        input logic [31:0] data
    );
        @(negedge clk);
        cpu_we = 1;
        cpu_waddr = addr;
        cpu_wdata = data;

        @(posedge clk);
        #1;

        @(negedge clk);
        cpu_we = 0;
    endtask

    // Monitor accelerator requests and completion
    always @(posedge clk) begin
        cycle_count = cycle_count + 1;

        if (start)
            start_cycle = cycle_count;

        if (debug_oe == 2'b11) begin
            read_pairs = read_pairs + 1;

            $display(
                "Cycle %0d: A addr=%h B addr=%h",
                cycle_count,
                debug_addr[31:0],
                debug_addr[63:32]
            );
        end

        #1;

        if (done && !result_captured) begin
            result_captured = 1;
            captured_result = result;
            done_cycle = cycle_count;
        end
    end

    initial begin
        $dumpfile("bambu_scratchpad.vcd");
        $dumpvars(0, tb_bambu_scratchpad);

        // TEST 1: Reset
        repeat (4) @(negedge clk);
        reset = 0;

        // TEST 2: Initialize both arrays
        $display("Initializing scratchpad...");

        for (int i = 0; i < 8; i++) begin
            write_word(i, i + 1);
            write_word(i + 8, i + 2);
        end

        $display("Initialization complete");

        // TEST 3: Launch accelerator
        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        // TEST 4: Wait for completion
        begin : wait_for_done
            integer timeout;
            timeout = 0;

            while (!result_captured && timeout < 30) begin
                @(negedge clk);
                timeout = timeout + 1;
            end
        end

        if (!result_captured)
            $fatal(1, "FAIL: Accelerator timeout");

        // TEST 5: Check result
        if (captured_result !== 32'd240)
            $fatal(1, "FAIL: Expected 240, got %0d",
                   captured_result);

        if (read_pairs != 8)
            $fatal(1, "FAIL: Expected 8 read pairs, got %0d",
                   read_pairs);

        $display("Result = %0d", captured_result);
        $display("Latency = %0d cycles",
                 done_cycle - start_cycle);

        $display("BAMBU + SCRATCHPAD: ALL PASS");

        $finish;
    end

endmodule
