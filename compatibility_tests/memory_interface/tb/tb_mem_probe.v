`timescale 1ns / 1ps
//=====================================================================
// Bambu accelerator memory-interface probe.
//
// Step 3 of the RV32I + Bambu feasibility study. Lives ONLY in
// compatibility_tests/memory_interface/. Reads hls_out/dot_product.v
// read-only and modifies nothing.
//
// Purpose: determine experimentally, not by inspection,
//   - the read-response latency the RTL actually requires
//   - whether both memory channels issue reads in the same cycle
//   - whether M_DataRdy influences behaviour at all
//   - whether addresses are byte- or word-based
//   - reset / start / done / return_port behaviour
//
// Build with -DREAD_LATENCY=n to model an n-cycle registered memory.
//   n = 0  combinational read (what the CPU's data_memory does today)
//   n = 1  one registered cycle
//   n = 2  two registered cycles
//
// Build with -DBREAK_DATARDY to hold M_DataRdy permanently low, which
// tests whether the accelerator observes it.
//=====================================================================

`ifndef READ_LATENCY
  `define READ_LATENCY 1
`endif

module tb_mem_probe;

    // ---------------- parameters ----------------
    localparam integer LAT     = `READ_LATENCY;
    localparam [31:0]  ADDR_A  = 32'h0000_0040;   // byte address of a[0]
    localparam [31:0]  ADDR_B  = 32'h0000_0080;   // byte address of b[0]
    localparam integer N       = 8;

    // ---------------- DUT signals ----------------
    reg         clock = 1'b0;
    reg         reset;                 // ACTIVE LOW (per generated RTL)
    reg         start_port;
    reg  [31:0] a, b;

    wire        done_port;
    wire [31:0] return_port;
    wire [1:0]  Mout_oe_ram, Mout_we_ram;
    wire [63:0] Mout_addr_ram, Mout_Wdata_ram;
    wire [11:0] Mout_data_ram_size;
    reg  [63:0] M_Rdata_ram;
    reg  [1:0]  M_DataRdy;

    dot_product dut (
        .clock(clock), .reset(reset), .start_port(start_port),
        .a(a), .b(b),
        .M_Rdata_ram(M_Rdata_ram), .M_DataRdy(M_DataRdy),
        .done_port(done_port), .return_port(return_port),
        .Mout_oe_ram(Mout_oe_ram), .Mout_we_ram(Mout_we_ram),
        .Mout_addr_ram(Mout_addr_ram), .Mout_Wdata_ram(Mout_Wdata_ram),
        .Mout_data_ram_size(Mout_data_ram_size)
    );

    always #5 clock = ~clock;

    // ---------------- memory model ----------------
    // Flat byte-addressed memory, 1024 words. Word index = addr >> 2.
    reg [31:0] mem [0:1023];

    wire [31:0] addr0 = Mout_addr_ram[31:0];
    wire [31:0] addr1 = Mout_addr_ram[63:32];
    wire        oe0   = Mout_oe_ram[0];
    wire        oe1   = Mout_oe_ram[1];
    wire [5:0]  siz0  = Mout_data_ram_size[5:0];
    wire [5:0]  siz1  = Mout_data_ram_size[11:6];

    wire [31:0] comb0 = mem[addr0 >> 2];
    wire [31:0] comb1 = mem[addr1 >> 2];

    reg [31:0] p0_0, p0_1, p0_2, p1_0, p1_1, p1_2;
    reg        r0_0, r0_1, r0_2, r1_0, r1_1, r1_2;

    always @(posedge clock) begin
        p0_0 <= oe0 ? comb0 : 32'h0;  r0_0 <= oe0;
        p0_1 <= p0_0;                 r0_1 <= r0_0;
        p0_2 <= p0_1;                 r0_2 <= r0_1;
        p1_0 <= oe1 ? comb1 : 32'h0;  r1_0 <= oe1;
        p1_1 <= p1_0;                 r1_1 <= r1_0;
        p1_2 <= p1_1;                 r1_2 <= r1_1;
    end

    // Select the modelled latency.
    always @(*) begin
        case (LAT)
            0: begin M_Rdata_ram = {oe1 ? comb1 : 32'h0, oe0 ? comb0 : 32'h0};
                     M_DataRdy   = {oe1, oe0}; end
            1: begin M_Rdata_ram = {p1_0, p0_0}; M_DataRdy = {r1_0, r0_0}; end
            2: begin M_Rdata_ram = {p1_1, p0_1}; M_DataRdy = {r1_1, r0_1}; end
            default: begin M_Rdata_ram = {p1_2, p0_2}; M_DataRdy = {r1_2, r0_2}; end
        endcase
`ifdef BREAK_DATARDY
        M_DataRdy = 2'b00;      // deliberately wrong: does the RTL care?
`endif
    end

    // ---------------- observation ----------------
    integer cyc = 0;
    integer n_req0 = 0, n_req1 = 0, n_simul = 0;
    integer first_req_cyc = -1, start_cyc = -1, done_cyc = -1;
    reg [31:0] result_at_done = 32'hX;
    integer i;
    reg running = 1'b0;

    always @(posedge clock) begin
        if (reset === 1'b1) begin
            cyc <= cyc + 1;
            if (oe0) n_req0 = n_req0 + 1;
            if (oe1) n_req1 = n_req1 + 1;
            if (oe0 && oe1) n_simul = n_simul + 1;
            if ((oe0 || oe1) && first_req_cyc < 0) first_req_cyc = cyc;
            if (oe0 || oe1)
                $display("cyc %0d | oe=%b%b addr0=0x%08h addr1=0x%08h siz=%0d/%0d | rdata0=0x%08h rdata1=0x%08h rdy=%b",
                         cyc, oe1, oe0, addr0, addr1, siz0, siz1,
                         M_Rdata_ram[31:0], M_Rdata_ram[63:32], M_DataRdy);
            if (done_port && done_cyc < 0) begin
                done_cyc = cyc;
                result_at_done = return_port;    // sample AT the done edge
                $display("cyc %0d | DONE asserted, return_port = %0d (0x%08h)",
                         cyc, return_port, return_port);
            end
        end
    end

    // ---------------- stimulus ----------------
    initial begin
`ifndef WAVEFILE
  `define WAVEFILE "../wave/probe.vcd"
`endif
        $dumpfile(`WAVEFILE);
        $dumpvars(0, tb_mem_probe);

        for (i = 0; i < 1024; i = i + 1) mem[i] = 32'hDEAD_BEEF;
        // a = {2,4,6,8,10,12,14,16}  b = {8,7,6,5,4,3,2,1}  -> 240
        for (i = 0; i < N; i = i + 1) begin
            mem[(ADDR_A >> 2) + i] = 2*(i+1);
            mem[(ADDR_B >> 2) + i] = N - i;
        end

        reset      = 1'b0;          // active low: asserted
        start_port = 1'b0;
        a = ADDR_A; b = ADDR_B;
        repeat (4) @(posedge clock);
        @(negedge clock) reset = 1'b1;   // release reset
        repeat (2) @(posedge clock);

        $display("=== READ_LATENCY = %0d ===", LAT);
        @(negedge clock) start_port = 1'b1; start_cyc = cyc;
        @(negedge clock) start_port = 1'b0;
`ifdef DROP_AB
        // Corrupt a/b N cycles after start: do they have to be held stable?
        repeat (`DROP_AB) @(negedge clock);
        a = 32'hDEAD_0000; b = 32'hBEEF_0000;
        $display("NOTE: a/b corrupted %0d cycle(s) after start", `DROP_AB);
`endif

        // Wait for done, with a timeout.
        fork : wait_done
            begin wait (done_port === 1'b1); disable wait_done; end
            begin repeat (200) @(posedge clock);
                  $display("TIMEOUT: done_port never asserted"); disable wait_done; end
        join

        repeat (3) @(posedge clock);

        $display("---- summary (LAT=%0d) ----", LAT);
        $display("  channel 0 read requests : %0d", n_req0);
        $display("  channel 1 read requests : %0d", n_req1);
        $display("  SIMULTANEOUS (both same cycle): %0d", n_simul);
        $display("  first request at cycle  : %0d", first_req_cyc);
        $display("  start at cycle          : %0d", start_cyc);
        $display("  done  at cycle          : %0d", done_cyc);
        if (done_cyc >= 0 && start_cyc >= 0)
            $display("  start -> done           : %0d cycles", done_cyc - start_cyc);
        $display("  return_port AT done     : %0d", result_at_done);
        $display("  return_port 3 cyc later : %0d  (not held - see report)", return_port);
        if (result_at_done === 32'd240)
            $display("RESULT: 240 CORRECT  (LAT=%0d SATISFIES the contract)", LAT);
        else
            $display("RESULT: %0d WRONG, expected 240  (LAT=%0d VIOLATES the contract)",
                     result_at_done, LAT);
        $finish;
    end

endmodule
