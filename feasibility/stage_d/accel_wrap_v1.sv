`timescale 1ns/1ps

// HARNESS SELF-TEST ONLY. This is not a Stage D variant.
//
// The V1 accelerator has the element count fixed at 8 and so has no n port.
// Wrapping it lets the variant testbenches be exercised against real generated
// RTL before any V2 configuration exists, which is the only way to know the
// harness itself works. n is checked rather than ignored, so a self-test run
// at the wrong element count fails loudly instead of passing by accident.

module accel_wrap (
    input  logic        clock,
    input  logic        reset_n,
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

    always_ff @(posedge clock)
        if (reset_n && start_port && n != 32'd8)
            $fatal(1, "accel_wrap_v1: V1 accelerator is fixed at 8 elements, got n=%0d", n);

    dot_product accel (
        .clock              (clock),
        .reset              (reset_n),
        .start_port         (start_port),
        .a                  (a),
        .b                  (b),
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
