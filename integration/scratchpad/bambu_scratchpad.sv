
`timescale 1ns/1ps

module bambu_scratchpad_top (
    input  logic        clk,
    input  logic        reset,  // Active HIGH
    input  logic        start,

    // CPU write interface
    input  logic        cpu_we,
    input  logic [3:0]  cpu_waddr,
    input  logic [31:0] cpu_wdata,

    // Accelerator outputs
    output logic        done,
    output logic [31:0] result,

    // Debug outputs
    output logic [1:0]  debug_oe,
    output logic [63:0] debug_addr
);

    // Bambu memory interface
    wire [63:0] mem_addr;
    wire [63:0] mem_wdata;
    wire [63:0] mem_rdata;

    wire [1:0]  mem_oe;
    wire [1:0]  mem_we;
    wire [11:0] mem_size;
    wire [1:0]  mem_ready;

    // Scratchpad word addresses
    wire [3:0] rd0_addr;
    wire [3:0] rd1_addr;

    // Registered read outputs
    wire [31:0] rd0_data;
    wire [31:0] rd1_data;

    // Convert Bambu byte addresses to word indices.
    // Scratchpad base address = 0x40.
    //
    // 0x40 -> index 0
    // 0x44 -> index 1
    // ...
    // 0x60 -> index 8
    // 0x7C -> index 15

    assign rd0_addr = mem_addr[5:2];
    assign rd1_addr = mem_addr[37:34];

    // Combine both read channels
    assign mem_rdata = {rd1_data, rd0_data};

    // This generated kernel ignores M_DataRdy
    assign mem_ready = 2'b11;

    // Debug signals
    assign debug_oe   = mem_oe;
    assign debug_addr = mem_addr;

    // Bambu-generated accelerator
    dot_product u_accel (
        .clock              (clk),
        .reset              (~reset),
        .start_port         (start),

        .a                  (32'h00000040),
        .b                  (32'h00000060),

        .done_port          (done),
        .return_port        (result),

        .Mout_addr_ram      (mem_addr),
        .Mout_Wdata_ram     (mem_wdata),
        .M_Rdata_ram       (mem_rdata),

        .Mout_oe_ram        (mem_oe),
        .Mout_we_ram        (mem_we),
        .Mout_data_ram_size (mem_size),
        .M_DataRdy          (mem_ready)
    );

    // Scratchpad instance
    scratchpad u_scratchpad (
        .clk       (clk),

        .cpu_we    (cpu_we),
        .cpu_waddr (cpu_waddr),
        .cpu_wdata (cpu_wdata),

        .rd0_en    (mem_oe[0]),
        .rd0_addr  (rd0_addr),
        .rd0_data  (rd0_data),

        .rd1_en    (mem_oe[1]),
        .rd1_addr  (rd1_addr),
        .rd1_data  (rd1_data)
    );

endmodule
