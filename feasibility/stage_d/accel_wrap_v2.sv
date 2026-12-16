`timescale 1ns/1ps

// Wrapper presenting the V2 accelerator (ports a, b, n) under a fixed name so
// the variant testbenches are independent of which configuration is compiled
// in. Pair this file with one variant's dot_product.v.
//
// accel_wrap_v1.sv presents the same interface over the V1 fixed-length
// accelerator and exists only to self-test the harness.

module accel_wrap (
    input  logic        clock,
    input  logic        reset_n,            // active low, as generated
    input  logic        start_port,
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  logic [31:0] n,
    input  logic [31:0] M_Rdata_ram,
    input  logic        M_DataRdy,
    output logic        done_port,
    output logic [31:0] return_port,
    output logic        Mout_oe_ram,
    output logic        Mout_we_ram,
    output logic [31:0] Mout_addr_ram,
    output logic [31:0] Mout_Wdata_ram,
    output logic [5:0]  Mout_data_ram_size
);

    dot_product accel (
        .clock              (clock),
        .reset              (reset_n),
        .start_port         (start_port),
        .a                  (a),
        .b                  (b),
        .n                  (n),
        .M_Rdata_ram        (M_Rdata_ram),
        .M_DataRdy          (M_DataRdy),
        .done_port          (done_port),
        .return_port        (return_port),
        .Mout_oe_ram        (Mout_oe_ram),
        .Mout_we_ram        (Mout_we_ram),
        .Mout_addr_ram      (Mout_addr_ram),
        .Mout_Wdata_ram     (Mout_Wdata_ram),
        .Mout_data_ram_size (Mout_data_ram_size)
    );

endmodule
