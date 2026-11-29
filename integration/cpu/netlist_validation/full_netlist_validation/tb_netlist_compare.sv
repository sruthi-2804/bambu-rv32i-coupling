`timescale 1ns/1ps
module tb_netlist_compare;
    reg clk = 0;
    reg reset = 1;
    always #5 clk = ~clk;

    wire [31:0] obs_wb_data;
    wire [4:0] obs_wb_rd;
    wire obs_wb_en;
    wire obs_spad_we;
    wire obs_dmem_we;
    wire [31:0] obs_store_addr;
    wire [31:0] obs_store_data;
    wire obs_accel_start;
    wire obs_accel_commit;
    wire obs_hold;
    wire [1:0] obs_bambu_oe;
    wire [1:0] obs_bambu_we;
    wire [31:0] obs_pc;

    riscv_cpu dut (
        .clk(clk), .reset(reset),
        .obs_wb_data(obs_wb_data),
        .obs_wb_rd(obs_wb_rd),
        .obs_wb_en(obs_wb_en),
        .obs_spad_we(obs_spad_we),
        .obs_dmem_we(obs_dmem_we),
        .obs_store_addr(obs_store_addr),
        .obs_store_data(obs_store_data),
        .obs_accel_start(obs_accel_start),
        .obs_accel_commit(obs_accel_commit),
        .obs_hold(obs_hold),
        .obs_bambu_oe(obs_bambu_oe),
        .obs_bambu_we(obs_bambu_we),
        .obs_pc(obs_pc)
    );

    integer trace_file;
    integer cycle_count = 0;
    integer spad_writes = 0;
    integer mem_writes = 0;
    integer launches = 0;
    integer commits = 0;
    integer paired_reads = 0;
    integer hold_cycles = 0;
    integer x10_seen = 0;
    integer x13_seen = 0;
    integer store_240_seen = 0;
    integer lw77_seen = 0;
    integer finished = 0;
    integer errors = 0;

    always @(posedge clk) begin
        if (!reset && !finished) begin
            cycle_count = cycle_count + 1;

            if (obs_wb_en) begin
                $fdisplay(trace_file, "%0d WB %0d %08h", cycle_count, obs_wb_rd, obs_wb_data);
                if (obs_wb_rd == 5'd10 && obs_wb_data === 32'd240) x10_seen = x10_seen + 1;
                if (obs_wb_rd == 5'd13 && obs_wb_data === 32'd245) x13_seen = x13_seen + 1;
                if (obs_wb_rd == 5'd7 && obs_wb_data === 32'd77) lw77_seen = lw77_seen + 1;
                if (obs_wb_rd == 5'd31 && obs_wb_data === 32'd1) finished = 1;
            end
            if (obs_spad_we) begin
                spad_writes = spad_writes + 1;
                $fdisplay(trace_file, "%0d SPAD %08h %08h", cycle_count, obs_store_addr, obs_store_data);
            end
            if (obs_dmem_we) begin
                mem_writes = mem_writes + 1;
                $fdisplay(trace_file, "%0d DMEM %08h %08h", cycle_count, obs_store_addr, obs_store_data);
                if (obs_store_addr == 32'd132 && obs_store_data === 32'd240)
                    store_240_seen = store_240_seen + 1;
            end
            if (obs_accel_start) launches = launches + 1;
            if (obs_accel_commit) commits = commits + 1;
            if (obs_hold) hold_cycles = hold_cycles + 1;
            if (obs_bambu_oe == 2'b11) paired_reads = paired_reads + 1;
            if (obs_bambu_we !== 2'b00) errors = errors + 1;
        end
    end

    initial begin
        trace_file = $fopen("events.trace", "w");
        if (!trace_file) $fatal(1, "Could not open events.trace");
        repeat (2) @(negedge clk);
        reset = 0;
        wait (finished || cycle_count >= 400);
        @(negedge clk);
        if (!finished) errors = errors + 1;
        if (spad_writes != 16) errors = errors + 1;
        if (mem_writes != 2) errors = errors + 1;
        if (launches != 1 || commits != 1) errors = errors + 1;
        if (paired_reads != 8 || hold_cycles <= 0) errors = errors + 1;
        if (x10_seen != 1 || x13_seen != 1) errors = errors + 1;
        if (lw77_seen != 1 || store_240_seen != 1) errors = errors + 1;
        $display("cycles=%0d spad=%0d dmem=%0d launch=%0d commit=%0d reads=%0d hold=%0d", cycle_count, spad_writes, mem_writes, launches, commits, paired_reads, hold_cycles);
        $display("x10=%0d x13=%0d lw77=%0d store240=%0d errors=%0d", x10_seen, x13_seen, lw77_seen, store_240_seen, errors);
        $fclose(trace_file);
        if (errors) $fatal(1, "FULL DESIGN CHECK FAILED");
        $display("FULL DESIGN CHECK PASS");
        $finish;
    end
endmodule
