`timescale 1ns/1ps

// Directed tests for dual_port_data_memory + bambu_mem_adapter.
//
// The accelerator is not instantiated here; the Bambu-side signals are driven
// directly so that cases the dot-product kernel never generates (writes,
// sub-word accesses, out-of-range addresses, port collisions) can still be
// covered.
//
// Timing convention: stimulus is applied on the falling edge so it is stable
// across the rising edge that the memory samples. A port B read issued in one
// cycle is checked in the next, which is the one-cycle latency the accelerator
// requires.

module tb_shared_memory;

    localparam int WORDS = 256;

    logic clk = 0;
    logic reset = 1;

    always #5 clk = ~clk;

    logic        cpu_read  = 0;
    logic        cpu_write = 0;
    logic [31:0] cpu_addr  = 0;
    logic [31:0] cpu_wdata = 0;
    logic [3:0]  cpu_be    = 4'b1111;
    wire  [31:0] cpu_rdata;

    logic        mout_oe    = 0;
    logic        mout_we    = 0;
    logic [31:0] mout_addr  = 0;
    logic [31:0] mout_wdata = 0;
    logic [5:0]  mout_size  = 6'd32;
    wire  [31:0] m_rdata;
    wire         m_datardy;
    wire         range_error;

    wire        accel_read;
    wire        accel_write;
    wire [31:0] accel_addr;
    wire [31:0] accel_wdata;
    wire [3:0]  accel_be;
    wire [31:0] accel_rdata;

    dual_port_data_memory #(.WORDS(WORDS)) mem (
        .clk        (clk),
        .cpu_read   (cpu_read),
        .cpu_write  (cpu_write),
        .cpu_addr   (cpu_addr),
        .cpu_wdata  (cpu_wdata),
        .cpu_be     (cpu_be),
        .cpu_rdata  (cpu_rdata),
        .accel_read (accel_read),
        .accel_write(accel_write),
        .accel_addr (accel_addr),
        .accel_wdata(accel_wdata),
        .accel_be   (accel_be),
        .accel_rdata(accel_rdata)
    );

    bambu_mem_adapter #(.ACCEL_ADDR_BASE(32'h0), .WORDS(WORDS)) adapter (
        .clk        (clk),
        .reset      (reset),
        .mout_oe    (mout_oe),
        .mout_we    (mout_we),
        .mout_addr  (mout_addr),
        .mout_wdata (mout_wdata),
        .mout_size  (mout_size),
        .m_rdata    (m_rdata),
        .m_datardy  (m_datardy),
        .accel_read (accel_read),
        .accel_write(accel_write),
        .accel_addr (accel_addr),
        .accel_wdata(accel_wdata),
        .accel_be   (accel_be),
        .accel_rdata(accel_rdata),
        .range_error(range_error)
    );

    int errors = 0;

    task automatic check(input string name,
                         input logic [31:0] got,
                         input logic [31:0] want);
        if (got !== want) begin
            $display("FAIL %-44s got 0x%08x want 0x%08x", name, got, want);
            errors++;
        end else begin
            $display("ok   %-44s 0x%08x", name, got);
        end
    endtask

    // One CPU store, applied for exactly one clock.
    task automatic cpu_store(input logic [31:0] addr,
                             input logic [31:0] data,
                             input logic [3:0]  be);
        @(negedge clk);
        cpu_addr = addr; cpu_wdata = data; cpu_be = be; cpu_write = 1;
        @(negedge clk);
        cpu_write = 0; cpu_be = 4'b1111;
    endtask

    task automatic cpu_load(input logic [31:0] addr,
                            output logic [31:0] data);
        @(negedge clk);
        cpu_addr = addr; cpu_read = 1;
        #1;
        data = cpu_rdata;
        cpu_read = 0;
    endtask

    // One accelerator read: issue in this cycle, data valid in the next.
    task automatic accel_load(input logic [31:0] addr,
                              input logic [5:0]  size,
                              output logic [31:0] data,
                              output logic rdy);
        @(negedge clk);
        mout_addr = addr; mout_size = size; mout_oe = 1;
        @(negedge clk);
        mout_oe = 0;
        data = m_rdata;
        rdy  = m_datardy;
    endtask

    task automatic accel_store(input logic [31:0] addr,
                               input logic [31:0] data,
                               input logic [5:0]  size);
        @(negedge clk);
        mout_addr = addr; mout_wdata = data; mout_size = size; mout_we = 1;
        @(negedge clk);
        mout_we = 0;
    endtask

    logic [31:0] rd;
    logic        rdy;

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;

        $display("== reset behaviour ==");
        check("m_datardy clear out of reset",   m_datardy,   0);
        check("range_error clear out of reset", range_error, 0);

        $display("== CPU word / halfword / byte writes ==");
        cpu_store(32'h020, 32'hDEADBEEF, 4'b1111);
        cpu_load(32'h020, rd);
        check("cpu word write", rd, 32'hDEADBEEF);

        // Byte lanes, one at a time, over a known background.
        cpu_store(32'h024, 32'h00000000, 4'b1111);
        cpu_store(32'h024, 32'hAABBCCDD, 4'b0001);
        cpu_load(32'h024, rd);
        check("cpu byte write lane 0", rd, 32'h000000DD);
        cpu_store(32'h024, 32'hAABBCCDD, 4'b0010);
        cpu_load(32'h024, rd);
        check("cpu byte write lane 1", rd, 32'h0000CCDD);
        cpu_store(32'h024, 32'hAABBCCDD, 4'b0100);
        cpu_load(32'h024, rd);
        check("cpu byte write lane 2", rd, 32'h00BBCCDD);
        cpu_store(32'h024, 32'hAABBCCDD, 4'b1000);
        cpu_load(32'h024, rd);
        check("cpu byte write lane 3", rd, 32'hAABBCCDD);

        cpu_store(32'h028, 32'h00000000, 4'b1111);
        cpu_store(32'h028, 32'h12345678, 4'b0011);
        cpu_load(32'h028, rd);
        check("cpu halfword write low",  rd, 32'h00005678);
        cpu_store(32'h028, 32'h12345678, 4'b1100);
        cpu_load(32'h028, rd);
        check("cpu halfword write high", rd, 32'h12345678);

        $display("== accelerator read sees CPU data, one-cycle latency ==");
        cpu_store(32'h030, 32'h0000002A, 4'b1111);
        accel_load(32'h030, 6'd32, rd, rdy);
        check("accel read of CPU word",      rd,  32'h0000002A);
        check("m_datardy asserted with data", {31'b0, rdy}, 32'h1);

        // With no request outstanding the strobe must fall again.
        @(negedge clk);
        check("m_datardy deasserted when idle", {31'b0, m_datardy}, 32'h0);

        $display("== back-to-back accelerator reads ==");
        for (int i = 0; i < 4; i++)
            cpu_store(32'h040 + 4*i, 32'h100 + i, 4'b1111);

        // Issue four consecutive reads with no gap and confirm the responses
        // come back in order, one per cycle.
        @(negedge clk);
        mout_size = 6'd32; mout_oe = 1; mout_addr = 32'h040;
        @(negedge clk);
        mout_addr = 32'h044;
        check("pipelined read 0", m_rdata, 32'h100);
        @(negedge clk);
        mout_addr = 32'h048;
        check("pipelined read 1", m_rdata, 32'h101);
        @(negedge clk);
        mout_addr = 32'h04C;
        check("pipelined read 2", m_rdata, 32'h102);
        @(negedge clk);
        mout_oe = 0;
        check("pipelined read 3", m_rdata, 32'h103);

        $display("== accelerator writes, CPU reads them back ==");
        accel_store(32'h050, 32'hCAFEF00D, 6'd32);
        cpu_load(32'h050, rd);
        check("accel word write visible to CPU", rd, 32'hCAFEF00D);

        // Sub-word accelerator writes exercise the bits-to-byte-enable decode.
        accel_store(32'h054, 32'h00000000, 6'd32);
        accel_store(32'h054, 32'h000000A5, 6'd8);
        cpu_load(32'h054, rd);
        check("accel byte write at offset 0", rd, 32'h000000A5);
        accel_store(32'h055, 32'h00005A00, 6'd8);
        cpu_load(32'h054, rd);
        check("accel byte write at offset 1", rd, 32'h00005AA5);
        accel_store(32'h056, 32'hBEEF0000, 6'd16);
        cpu_load(32'h054, rd);
        check("accel halfword write at offset 2", rd, 32'hBEEF5AA5);

        $display("== same-address behaviour ==");
        // CPU write and accelerator read of the same word on the same edge:
        // the read is served from the pre-write contents.
        cpu_store(32'h060, 32'h11111111, 4'b1111);
        @(negedge clk);
        cpu_addr = 32'h060; cpu_wdata = 32'h22222222; cpu_be = 4'b1111; cpu_write = 1;
        mout_addr = 32'h060; mout_size = 6'd32; mout_oe = 1;
        @(negedge clk);
        cpu_write = 0; mout_oe = 0;
        check("collision: accel read gets pre-write value", m_rdata, 32'h11111111);
        cpu_load(32'h060, rd);
        check("collision: CPU write still committed", rd, 32'h22222222);

        // CPU write and accelerator write to the same word: CPU wins, so an
        // architectural store can never be dropped.
        @(negedge clk);
        cpu_addr = 32'h064; cpu_wdata = 32'hC0DE0001; cpu_be = 4'b1111; cpu_write = 1;
        mout_addr = 32'h064; mout_wdata = 32'hBAD0BAD0; mout_size = 6'd32; mout_we = 1;
        @(negedge clk);
        cpu_write = 0; mout_we = 0;
        cpu_load(32'h064, rd);
        check("collision: CPU write beats accel write", rd, 32'hC0DE0001);

        // Different addresses in the same cycle must both land.
        @(negedge clk);
        cpu_addr = 32'h068; cpu_wdata = 32'h0000AAAA; cpu_be = 4'b1111; cpu_write = 1;
        mout_addr = 32'h06C; mout_wdata = 32'h0000BBBB; mout_size = 6'd32; mout_we = 1;
        @(negedge clk);
        cpu_write = 0; mout_we = 0;
        cpu_load(32'h068, rd);
        check("concurrent write, CPU side",   rd, 32'h0000AAAA);
        cpu_load(32'h06C, rd);
        check("concurrent write, accel side", rd, 32'h0000BBBB);

        $display("== out-of-range accelerator access ==");
        check("range_error still clear", range_error, 0);
        // WORDS=256 covers byte addresses 0x000-0x3FF. 0x400 is the first word
        // past the end and would otherwise wrap onto word 0.
        cpu_store(32'h000, 32'h600D600D, 4'b1111);
        accel_load(32'h400, 6'd32, rd, rdy);
        check("out-of-range read is not served", {31'b0, rdy}, 32'h0);
        check("range_error latched", range_error, 1);
        cpu_load(32'h000, rd);
        check("word 0 not corrupted by wrap", rd, 32'h600D600D);

        $display("----");
        if (errors != 0)
            $fatal(1, "FAIL tb_shared_memory: %0d error(s)", errors);

        $display("PASS tb_shared_memory");
        $finish;
    end

endmodule
