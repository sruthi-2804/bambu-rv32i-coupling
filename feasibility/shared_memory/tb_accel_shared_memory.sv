`timescale 1ns/1ps

// Stage A end-to-end proof: the CPU writes both operand arrays into the shared
// data memory through port A, and the real Bambu-generated single-channel
// accelerator reads them back through port B and computes the dot product.
//
// No scratchpad, no mock accelerator, no preloaded array. The only path the
// operands take into the accelerator is a sequence of CPU stores.
//
// Build with -GACCEL_BASE=<n> to re-run the whole thing with a non-zero
// accelerator address base, which exercises the adapter's address translation.

module tb_accel_shared_memory #(
    parameter logic [31:0] ACCEL_BASE = 32'h0000_0000
);

    localparam int WORDS = 256;

    // CPU-side byte addresses of the two operand arrays.
    localparam logic [31:0] A_ADDR = 32'h0000_0100;
    localparam logic [31:0] B_ADDR = 32'h0000_0140;

    logic clk = 0;
    logic reset = 1;                 // active high, CPU convention
    logic start = 0;

    always #5 clk = ~clk;

    // CPU port A
    logic        cpu_read  = 0;
    logic        cpu_write = 0;
    logic [31:0] cpu_addr  = 0;
    logic [31:0] cpu_wdata = 0;
    logic [3:0]  cpu_be    = 4'b1111;
    wire  [31:0] cpu_rdata;

    // Accelerator port B, driven by the adapter
    wire        accel_read;
    wire        accel_write;
    wire [31:0] accel_addr;
    wire [31:0] accel_wdata;
    wire [3:0]  accel_be;
    wire [31:0] accel_rdata;

    // Bambu side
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

    // The generated RTL takes an ACTIVE LOW reset; the CPU domain is active
    // high, so it is inverted here at the single point of contact.
    dot_product accel (
        .clock              (clk),
        .reset              (~reset),
        .start_port         (start),
        .a                  (A_ADDR + ACCEL_BASE),
        .b                  (B_ADDR + ACCEL_BASE),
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

    int errors = 0;
    int cycle = 0;
    int start_cycle = -1;
    int done_cycle = -1;
    int reads_seen = 0;

    always_ff @(posedge clk) begin
        if (!reset) begin
            cycle <= cycle + 1;
            if (accel_read) reads_seen <= reads_seen + 1;
        end
    end

    task automatic cpu_store(input logic [31:0] addr,
                             input logic [31:0] data,
                             input logic [3:0]  be);
        @(negedge clk);
        cpu_addr  = addr;
        cpu_wdata = data;
        cpu_be    = be;
        cpu_write = 1;
        @(negedge clk);
        cpu_write = 0;
        cpu_be    = 4'b1111;
    endtask

    task automatic check(input string name,
                         input int unsigned got,
                         input int unsigned want);
        if (got !== want) begin
            $display("FAIL %-40s got %0d want %0d", name, $signed(got), $signed(want));
            errors++;
        end else begin
            $display("ok   %-40s %0d", name, $signed(got));
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        @(negedge clk);

        // The CPU initialises both operand arrays with ordinary word stores.
        // a = {2,4,6,8,10,12,14,16}, b = {8,7,6,5,4,3,2,1}; expected 240.
        for (int i = 0; i < 8; i++)
            cpu_store(A_ADDR + 4*i, 2 * (i + 1), 4'b1111);
        for (int i = 0; i < 8; i++)
            cpu_store(B_ADDR + 4*i, 8 - i, 4'b1111);

        // Read one back through port A to confirm the stores landed.
        @(negedge clk);
        cpu_read = 1;
        cpu_addr = A_ADDR + 4*3;
        #1;
        check("cpu readback a[3]", cpu_rdata, 8);
        cpu_addr = B_ADDR + 4*3;
        #1;
        check("cpu readback b[3]", cpu_rdata, 5);
        cpu_read = 0;

        // Hand off to the accelerator. The CPU stays off port A from here,
        // which is what the blocking DOTACC guarantees in the real pipeline.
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
                repeat (500) @(posedge clk);
                $display("FAIL accelerator never asserted done_port");
                errors++;
            end
        join_any
        disable fork;

        @(posedge clk);

        $display("----");
        $display("accel_base      : 0x%08x", ACCEL_BASE);
        $display("port B reads    : %0d", reads_seen);
        $display("cycles start->done: %0d", done_cycle - start_cycle);

        check("dot product through shared memory", result, 240);
        check("port B read count", reads_seen, 16);
        check("range_error clear", range_error, 0);

        $display("----");
        if (errors != 0)
            $fatal(1, "FAIL tb_accel_shared_memory: %0d error(s)", errors);

        $display("PASS tb_accel_shared_memory (base 0x%08x)", ACCEL_BASE);
        $finish;
    end

endmodule
