`timescale 1ns/1ps

// Stage D functional check: one accelerator variant, driven at a chosen element
// count, reading operands that reached the shared memory only through CPU
// stores on port A.
//
// Build with -GN=<count> and optionally -GACCEL_BASE=<addr>. The expected
// result is computed from the same values the testbench wrote rather than
// hardcoded, so the element count can be swept without a table of answers.
//
// Operands: a[i] = 2*(i+1), b[i] = 8-i. b goes negative past i=8, so counts
// above 8 exercise signed accumulation and a negative result.

module tb_variant_shared_memory #(
    parameter int          N          = 8,
    parameter logic [31:0] ACCEL_BASE = 32'h0000_0000
);

    localparam int WORDS = 256;

    // Word 64 and word 128 of the data memory, leaving room for 64 elements
    // per array before either runs into the other.
    localparam logic [31:0] A_ADDR = 32'h0000_0100;
    localparam logic [31:0] B_ADDR = 32'h0000_0200;
    localparam int MAX_N = 64;

    logic clk = 0;
    logic reset = 1;                 // active high, CPU convention
    logic start = 0;

    always #5 clk = ~clk;

    logic        cpu_read  = 0;
    logic        cpu_write = 0;
    logic [31:0] cpu_addr  = 0;
    logic [31:0] cpu_wdata = 0;
    logic [3:0]  cpu_be    = 4'b1111;
    wire  [31:0] cpu_rdata;

    wire        accel_read;
    wire        accel_write;
    wire [31:0] accel_addr;
    wire [31:0] accel_wdata;
    wire [3:0]  accel_be;
    wire [31:0] accel_rdata;

    wire        mout_oe;
    wire        mout_we;
    wire [31:0] mout_addr;
    wire [31:0] mout_wdata;
    wire [5:0]  mout_size;
    wire [31:0] m_rdata;
    wire        m_datardy;
    wire        range_error;

    wire        done;
    wire [31:0] result;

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

    bambu_mem_adapter #(
        .ACCEL_ADDR_BASE(ACCEL_BASE),
        .WORDS          (WORDS)
    ) adapter (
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

    accel_wrap accel (
        .clock              (clk),
        .reset_n            (~reset),
        .start_port         (start),
        .a                  (A_ADDR + ACCEL_BASE),
        .b                  (B_ADDR + ACCEL_BASE),
        .n                  (N),
        .M_Rdata_ram        (m_rdata),
        .M_DataRdy          (m_datardy),
        .done_port          (done),
        .return_port        (result),
        .Mout_oe_ram        (mout_oe),
        .Mout_we_ram        (mout_we),
        .Mout_addr_ram      (mout_addr),
        .Mout_Wdata_ram     (mout_wdata),
        .Mout_data_ram_size (mout_size)
    );

    function automatic int a_val(input int i);
        return 2 * (i + 1);
    endfunction

    function automatic int b_val(input int i);
        return 8 - i;
    endfunction

    int errors = 0;
    int cycle = 0;
    int start_cycle = -1;
    int done_cycle = -1;
    int reads_seen = 0;
    int expected = 0;

    always_ff @(posedge clk) begin
        if (!reset) begin
            cycle <= cycle + 1;
            if (accel_read) reads_seen <= reads_seen + 1;
        end
    end

    task automatic cpu_store(input logic [31:0] addr, input logic [31:0] data);
        @(negedge clk);
        cpu_addr  = addr;
        cpu_wdata = data;
        cpu_be    = 4'b1111;
        cpu_write = 1;
        @(negedge clk);
        cpu_write = 0;
    endtask

    task automatic check(input string name, input int got, input int want);
        if (got !== want) begin
            $display("FAIL %-36s got %0d want %0d", name, got, want);
            errors++;
        end else begin
            $display("ok   %-36s %0d", name, got);
        end
    endtask

    initial begin
        if (N < 1 || N > MAX_N)
            $fatal(1, "N must be 1..%0d, got %0d", MAX_N, N);

        for (int i = 0; i < N; i++)
            expected += a_val(i) * b_val(i);

        // Anchor: at 8 elements these operands are the same ones V1 and the
        // Stage A tests use, so the harness is wrong if it expects anything
        // other than their known result.
        if (N == 8 && expected != 240)
            $fatal(1, "harness error: expected %0d at N=8, should be 240", expected);
        if (expected == 0)
            $fatal(1, "N=%0d gives expected 0, too weak to distinguish from a dead accelerator", N);

        repeat (3) @(negedge clk);
        reset = 0;
        @(negedge clk);

        for (int i = 0; i < N; i++) cpu_store(A_ADDR + 4*i, a_val(i));
        for (int i = 0; i < N; i++) cpu_store(B_ADDR + 4*i, b_val(i));

        @(negedge clk);
        cpu_read = 1;
        cpu_addr = A_ADDR + 4*(N-1);
        #1;
        check("cpu readback last a", $signed(cpu_rdata), a_val(N-1));
        cpu_addr = B_ADDR + 4*(N-1);
        #1;
        check("cpu readback last b", $signed(cpu_rdata), b_val(N-1));
        cpu_read = 0;

        // The CPU leaves port A alone from here, as blocking DOTACC guarantees.
        @(negedge clk);
        start = 1;
        @(negedge clk);
        start = 0;
        start_cycle = cycle;

        fork
            begin
                wait (done == 1'b1);
                done_cycle = cycle;
            end
            begin
                repeat (8000) @(posedge clk);
                $display("FAIL accelerator never asserted done_port");
                errors++;
            end
        join_any
        disable fork;

        @(posedge clk);

        $display("----");
        $display("n               : %0d", N);
        $display("accel_base      : 0x%08x", ACCEL_BASE);
        $display("port B reads    : %0d", reads_seen);
        $display("integrated cycles: %0d", done_cycle - start_cycle);

        check("dot product", $signed(result), expected);
        check("port B read count", reads_seen, 2 * N);
        check("range_error clear", range_error, 0);

        if (errors != 0)
            $fatal(1, "FAIL tb_variant_shared_memory n=%0d: %0d error(s)", N, errors);

        $display("PASS tb_variant_shared_memory n=%0d result=%0d cycles=%0d",
                 N, expected, done_cycle - start_cycle);
        $finish;
    end

endmodule
