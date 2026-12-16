`timescale 1ns/1ps

// Stage D protocol check: how many cycles of read latency does this variant
// actually tolerate?
//
// Stage A established that the V1 MEM_ACC_11 accelerator ignores M_DataRdy and
// is statically scheduled against a 1-cycle memory. That is a property of the
// generated schedule, not of the interface, so it has to be re-measured for
// every variant rather than assumed: a different scheduling or chaining option
// could plausibly produce a different fixed latency.
//
// Run with +latency=N to delay the response by N cycles. The driving script
// sweeps N and records which values the variant accepts.

module tb_variant_latency #(
    parameter int          N         = 8,
    parameter logic [31:0] BASE_ADDR = 32'h4000_0000
);

    localparam logic [31:0] A_BASE  = BASE_ADDR + 32'h0000_0100;
    localparam logic [31:0] B_BASE  = BASE_ADDR + 32'h0000_0200;
    localparam int          MAX_LAT = 8;
    localparam int          MEM_BYTES = 1024;

    int latency = 1;

    logic clk = 0;
    logic reset_n = 0;
    logic start = 0;

    wire        done;
    wire [31:0] result;
    wire        mout_oe;
    wire        mout_we;
    wire [31:0] mout_addr;
    wire [31:0] mout_wdata;
    wire [5:0]  mout_size;

    logic        m_datardy;
    logic [31:0] m_rdata;

    always #5 clk = ~clk;

    accel_wrap dut (
        .clock              (clk),
        .reset_n            (reset_n),
        .start_port         (start),
        .a                  (A_BASE),
        .b                  (B_BASE),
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

    logic [7:0] mem [0:MEM_BYTES-1];

    function automatic int a_val(input int i);
        return 2 * (i + 1);
    endfunction

    function automatic int b_val(input int i);
        return 8 - i;
    endfunction

    function automatic logic [31:0] word_at(input logic [31:0] addr);
        logic [31:0] off;
        off = addr - BASE_ADDR;
        return {mem[off+3], mem[off+2], mem[off+1], mem[off]};
    endfunction

    wire in_range = mout_oe && mout_addr >= BASE_ADDR
                 && (mout_addr - BASE_ADDR) < MEM_BYTES;

    // Response pipeline: a request presented at stage 0 emerges `latency`
    // cycles later. latency=1 reproduces Bambu's own reference model.
    logic        rsp_valid [0:MAX_LAT];
    logic [31:0] rsp_data  [0:MAX_LAT];

    always_ff @(posedge clk) begin
        if (!reset_n) begin
            for (int s = 0; s <= MAX_LAT; s++) begin
                rsp_valid[s] <= 1'b0;
                rsp_data[s]  <= 32'b0;
            end
        end else begin
            rsp_valid[0] <= in_range;
            rsp_data[0]  <= in_range ? word_at(mout_addr) : 32'b0;
            for (int s = 1; s <= MAX_LAT; s++) begin
                rsp_valid[s] <= rsp_valid[s-1];
                rsp_data[s]  <= rsp_data[s-1];
            end
        end
    end

    always_comb begin
        m_datardy = rsp_valid[latency-1];
        m_rdata   = rsp_data[latency-1];
    end

    int cycle = 0;
    int start_cycle = -1;
    int done_cycle = -1;
    int issued = 0;
    int expected = 0;

    always_ff @(posedge clk) begin
        if (reset_n) begin
            cycle <= cycle + 1;
            if (in_range) issued <= issued + 1;
        end
    end

    initial begin
        if (!$value$plusargs("latency=%d", latency))
            latency = 1;
        if (latency < 1 || latency > MAX_LAT)
            $fatal(1, "latency must be 1..%0d", MAX_LAT);

        for (int i = 0; i < N; i++)
            expected += a_val(i) * b_val(i);

        for (int i = 0; i < MEM_BYTES; i++) mem[i] = 8'h00;
        for (int i = 0; i < N; i++) begin
            logic [31:0] av = a_val(i);
            logic [31:0] bv = b_val(i);
            for (int k = 0; k < 4; k++) begin
                mem[(A_BASE - BASE_ADDR) + 4*i + k] = av[8*k +: 8];
                mem[(B_BASE - BASE_ADDR) + 4*i + k] = bv[8*k +: 8];
            end
        end

        repeat (4) @(posedge clk);
        reset_n = 1;
        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
        start_cycle = cycle;

        fork
            begin
                wait (done == 1'b1);
                done_cycle = cycle;
            end
            begin
                repeat (8000) @(posedge clk);
                $fatal(1, "FAIL: no done_port with latency=%0d (hang)", latency);
            end
        join_any
        disable fork;

        @(posedge clk);

        $display("latency=%0d n=%0d cycles=%0d issued=%0d result=%0d expected=%0d",
                 latency, N, done_cycle - start_cycle, issued,
                 $signed(result), expected);

        if ($signed(result) !== expected)
            $fatal(1, "FAIL: latency=%0d produced %0d, expected %0d",
                   latency, $signed(result), expected);

        $display("PASS: latency=%0d tolerated", latency);
        $finish;
    end

endmodule
