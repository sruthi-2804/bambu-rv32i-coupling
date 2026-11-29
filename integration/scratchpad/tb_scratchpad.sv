module tb_scratchpad;

    logic clk = 0;

    // CPU write interface
    logic        cpu_we = 0;
    logic [3:0]  cpu_waddr = 0;
    logic [31:0] cpu_wdata = 0;

    // Accelerator read interface
    logic        rd0_en = 0;
    logic [3:0]  rd0_addr = 0;
    logic [31:0] rd0_data;

    logic        rd1_en = 0;
    logic [3:0]  rd1_addr = 0;
    logic [31:0] rd1_data;

    integer errors = 0;

    // Clock period = 10 ns
    always #5 clk = ~clk;

    // DUT
    scratchpad dut (
        .clk(clk),

        .cpu_we(cpu_we),
        .cpu_waddr(cpu_waddr),
        .cpu_wdata(cpu_wdata),

        .rd0_en(rd0_en),
        .rd0_addr(rd0_addr),
        .rd0_data(rd0_data),

        .rd1_en(rd1_en),
        .rd1_addr(rd1_addr),
        .rd1_data(rd1_data)
    );

    // Input arrays
    logic [31:0] a [0:7];
    logic [31:0] b [0:7];

    initial begin

        a[0]=1; a[1]=2; a[2]=3; a[3]=4;
        a[4]=5; a[5]=6; a[6]=7; a[7]=8;

        b[0]=2; b[1]=3; b[2]=4; b[3]=5;
        b[4]=6; b[5]=7; b[6]=8; b[7]=9;

        $dumpfile("scratchpad.vcd");
        $dumpvars(0, tb_scratchpad);

        // ------------------------
        // TEST 1: Write 16 words
        // ------------------------

        $display("TEST 1: Writing arrays");

        for (int i=0; i<8; i++) begin
            @(negedge clk);
            cpu_we    = 1;
            cpu_waddr = i;
            cpu_wdata = a[i];

            @(negedge clk);
            cpu_waddr = i+8;
            cpu_wdata = b[i];
        end

        @(negedge clk);
        cpu_we = 0;

        // ------------------------
        // TEST 2: Simultaneous reads
        // ------------------------

        $display("TEST 2: Dual-channel reads");

        for (int i=0; i<8; i++) begin

            @(negedge clk);

            rd0_en   = 1;
            rd1_en   = 1;

            rd0_addr = i;
            rd1_addr = i+8;

            // Memory samples addresses here
            @(posedge clk);

            // Allow nonblocking assignments to update
            #1;

            if (rd0_data !== a[i]) begin
                $display("FAIL: A[%0d] expected %0d got %0d",
                         i, a[i], rd0_data);
                errors++;
            end

            if (rd1_data !== b[i]) begin
                $display("FAIL: B[%0d] expected %0d got %0d",
                         i, b[i], rd1_data);
                errors++;
            end

            $display("Cycle %0d: A=%0d B=%0d",
                     i, rd0_data, rd1_data);

        end

        @(negedge clk);
        rd0_en = 0;
        rd1_en = 0;

        // ------------------------
        // FINAL RESULT
        // ------------------------

        if (errors == 0)
            $display("SCRATCHPAD TEST: ALL PASS");
        else
            $fatal(1, "SCRATCHPAD TEST: %0d ERRORS", errors);

        $finish;

    end

endmodule
