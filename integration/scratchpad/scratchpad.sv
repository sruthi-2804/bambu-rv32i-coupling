
module scratchpad (
    input  logic        clk,

    // CPU write port
    input  logic        cpu_we,
    input  logic [3:0]  cpu_waddr,
    input  logic [31:0] cpu_wdata,

    // Accelerator read channel 0
    input  logic        rd0_en,
    input  logic [3:0]  rd0_addr,
    output logic [31:0] rd0_data,

    // Accelerator read channel 1
    input  logic        rd1_en,
    input  logic [3:0]  rd1_addr,
    output logic [31:0] rd1_data
);

    // 16 words, 32 bits per word
    logic [31:0] mem [0:15];

    // CPU writes into scratchpad
    always_ff @(posedge clk) begin
        if (cpu_we)
            mem[cpu_waddr] <= cpu_wdata;
    end

    // Accelerator reads
    always_ff @(posedge clk) begin

        if (rd0_en)
            rd0_data <= mem[rd0_addr];

        if (rd1_en)
            rd1_data <= mem[rd1_addr];

    end

endmodule
