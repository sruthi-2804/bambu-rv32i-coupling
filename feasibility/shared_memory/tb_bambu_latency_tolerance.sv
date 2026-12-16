`timescale 1ns/1ps

// Does the generated accelerator tolerate a memory slower than the 1-cycle
// reference model, or does it assume a fixed latency?
//
// This matters because the shared data memory has to serve the CPU on port A
// as well. If the accelerator tolerates a variable response delay then port B
// may be arbitrated; if it does not, the memory must guarantee a fixed 1-cycle
// response and the CPU must be held off port A for the whole accelerator run.
//
// Run with +latency=N to delay M_DataRdy by N cycles (N >= 1).
// N=1 reproduces the reference model.

module tb_bambu_latency_tolerance;

    localparam logic [31:0] BASE_ADDR = 32'h4000_0000;
    localparam logic [31:0] A_BASE    = 32'h4000_0000;
    localparam logic [31:0] B_BASE    = 32'h4000_0020;
    localparam int MAX_LAT = 8;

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

    dot_product dut (
        .clock              (clk),
        .reset              (reset_n),
        .start_port         (start),
        .a                  (A_BASE),
        .b                  (B_BASE),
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

    logic [7:0] mem [0:1023];

    function automatic logic [31:0] word_at(input logic [31:0] addr);
        logic [31:0] off;
        off = addr - BASE_ADDR;
        return {mem[off+3], mem[off+2], mem[off+1], mem[off]};
    endfunction

    // Response pipeline: a request entering at stage 0 emerges `latency`
    // cycles later. Stage 0 is the cycle the request is presented.
    logic        rsp_valid [0:MAX_LAT];
    logic [31:0] rsp_data  [0:MAX_LAT];

    always_ff @(posedge clk) begin
        if (!reset_n) begin
            for (int s = 0; s <= MAX_LAT; s++) begin
                rsp_valid[s] <= 1'b0;
                rsp_data[s]  <= 32'b0;
            end
        end else begin
            rsp_valid[0] <= mout_oe && mout_addr >= BASE_ADDR;
            rsp_data[0]  <= (mout_oe && mout_addr >= BASE_ADDR)
                          ? word_at(mout_addr) : 32'b0;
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
    int max_outstanding = 0;
    int outstanding = 0;

    always_ff @(posedge clk) begin
        if (reset_n) begin
            cycle <= cycle + 1;
            if (mout_oe && mout_addr >= BASE_ADDR)
                issued <= issued + 1;
            outstanding <= outstanding
                         + ((mout_oe && mout_addr >= BASE_ADDR) ? 1 : 0)
                         - (m_datardy ? 1 : 0);
            if (outstanding > max_outstanding)
                max_outstanding <= outstanding;
        end
    end

    initial begin
        if (!$value$plusargs("latency=%d", latency))
            latency = 1;
        if (latency < 1 || latency > MAX_LAT)
            $fatal(1, "latency must be 1..%0d", MAX_LAT);

        for (int i = 0; i < 1024; i++) mem[i] = 8'h00;
        for (int i = 0; i < 8; i++) begin
            int unsigned av = 2 * (i + 1);
            int unsigned bv = 8 - i;
            for (int b = 0; b < 4; b++) begin
                mem[(A_BASE - BASE_ADDR) + 4*i + b] = av[8*b +: 8];
                mem[(B_BASE - BASE_ADDR) + 4*i + b] = bv[8*b +: 8];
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
                repeat (4000) @(posedge clk);
                $fatal(1, "FAIL: no done_port with latency=%0d (hang)", latency);
            end
        join_any
        disable fork;

        @(posedge clk);

        $display("latency=%0d  cycles=%0d  issued=%0d  max_outstanding=%0d  result=%0d",
                 latency, done_cycle - start_cycle, issued,
                 max_outstanding, $signed(result));

        if ($signed(result) !== 240)
            $fatal(1, "FAIL: latency=%0d produced %0d, expected 240",
                   latency, $signed(result));

        $display("PASS: latency=%0d tolerated, result 240", latency);
        $finish;
    end

endmodule
