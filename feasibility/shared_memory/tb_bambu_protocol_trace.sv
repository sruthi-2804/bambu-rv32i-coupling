`timescale 1ns/1ps

// Measures the memory protocol that the Bambu-generated single-channel
// accelerator actually drives, using the real generated RTL from
// feasibility/bambu_single_channel_test/dot_product.v.
//
// The memory here is a deliberate re-implementation of the reference model in
// Bambu's own generated testbench (TestbenchMEMMinimal with MEM_DELAY_READ=2,
// MEM_DELAY_WRITE=1, base_addr=0x40000000). If this testbench reproduces the
// standalone result of 240, the protocol notes below are confirmed against
// hardware rather than inferred from reading the generator.
//
// Protocol as read out of the reference model:
//   - reset is ACTIVE LOW (flipflop_AR: always @(posedge clock or negedge reset))
//   - Mout_addr_ram is a full byte address in Bambu's own address space, and
//     the model ignores anything below base_addr
//   - Mout_data_ram_size is the access width in BITS, not bytes
//   - a read is captured on the posedge that presents it and the data comes
//     back registered, so M_DataRdy/M_Rdata_ram are valid the FOLLOWING cycle
//   - the accelerator has no back-pressure input, so the memory must accept a
//     new request every cycle and keep responses in order

module tb_bambu_protocol_trace;

    localparam logic [31:0] BASE_ADDR = 32'h4000_0000;
    localparam logic [31:0] A_BASE    = 32'h4000_0000;
    localparam logic [31:0] B_BASE    = 32'h4000_0020;

    logic clk = 0;
    logic reset_n = 0;          // active low, as the generated RTL expects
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

    // Byte-addressed backing store covering 1 KB from BASE_ADDR.
    logic [7:0] mem [0:1023];

    function automatic logic [31:0] word_at(input logic [31:0] addr);
        logic [31:0] off;
        off = addr - BASE_ADDR;
        return {mem[off+3], mem[off+2], mem[off+1], mem[off]};
    endfunction

    // Read path: capture the request on this posedge, present data next cycle.
    always_ff @(posedge clk) begin
        if (!reset_n) begin
            m_datardy <= 1'b0;
            m_rdata   <= 32'b0;
        end else begin
            m_datardy <= 1'b0;
            m_rdata   <= 32'b0;
            if (mout_oe && mout_addr >= BASE_ADDR) begin
                m_rdata   <= word_at(mout_addr);
                m_datardy <= 1'b1;
            end
            if (mout_we && mout_addr >= BASE_ADDR)
                m_datardy <= 1'b1;
        end
    end

    // Write path, kept separate so a write cannot be lost behind the read mux.
    always_ff @(posedge clk) begin
        if (reset_n && mout_we && mout_addr >= BASE_ADDR) begin
            for (int b = 0; b < 4; b++)
                if (b * 8 < int'(mout_size))
                    mem[(mout_addr - BASE_ADDR) + b] <= mout_wdata[8*b +: 8];
        end
    end

    // Protocol observation
    int cycle      = 0;
    int issued     = 0;
    int completed  = 0;
    int outstanding = 0;
    int max_outstanding = 0;
    int start_cycle = -1;
    int done_cycle  = -1;
    int size_seen   = -1;

    always_ff @(posedge clk) begin
        if (reset_n) begin
            cycle <= cycle + 1;

            if (mout_oe && mout_we)
                $fatal(1, "FAIL: oe and we asserted together at cycle %0d", cycle);

            if ((mout_oe || mout_we) && mout_addr >= BASE_ADDR) begin
                issued <= issued + 1;
                if (size_seen == -1)
                    size_seen <= int'(mout_size);
                else if (size_seen != int'(mout_size))
                    $display("note: access size changed %0d -> %0d",
                             size_seen, mout_size);
                $display("  cyc %0d  REQ  %s addr=0x%08x size=%0d bits",
                         cycle, mout_oe ? "RD" : "WR", mout_addr, mout_size);
            end

            if (m_datardy) begin
                completed <= completed + 1;
                $display("  cyc %0d  RSP  data=%0d", cycle, $signed(m_rdata));
            end

            outstanding <= outstanding
                         + ((mout_oe || mout_we) && mout_addr >= BASE_ADDR)
                         - m_datardy;
            if (outstanding > max_outstanding)
                max_outstanding <= outstanding;
        end
    end

    initial begin
        // a = {2,4,6,8,10,12,14,16}, b = {8,7,6,5,4,3,2,1}; expected 240.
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
        $display("start asserted at cycle %0d", start_cycle);

        fork
            begin
                wait (done == 1'b1);
                done_cycle = cycle;
            end
            begin
                repeat (2000) @(posedge clk);
                $fatal(1, "FAIL: accelerator never asserted done_port");
            end
        join_any
        disable fork;

        @(posedge clk);

        $display("----");
        $display("done at cycle %0d (%0d cycles after start)",
                 done_cycle, done_cycle - start_cycle);
        $display("requests issued      : %0d", issued);
        $display("responses completed  : %0d", completed);
        $display("max outstanding reqs : %0d", max_outstanding);
        $display("access size (bits)   : %0d", size_seen);
        $display("return_port          : %0d", $signed(result));
        $display("----");

        if ($signed(result) !== 240)
            $fatal(1, "FAIL: expected 240, got %0d", $signed(result));
        if (issued != 16)
            $fatal(1, "FAIL: expected 16 loads for 8 elements, saw %0d", issued);
        if (size_seen != 32)
            $fatal(1, "FAIL: expected 32-bit accesses, saw %0d", size_seen);

        $display("PASS: protocol reproduced, dot product = 240");
        $finish;
    end

endmodule
