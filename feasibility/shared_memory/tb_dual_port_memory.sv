`timescale 1ns/1ps

module tb_dual_port_memory;

    logic clk = 0;
    logic reset = 1;

    logic cpu_read = 0;
    logic cpu_write = 0;
    logic [31:0] cpu_addr = 0;
    logic [31:0] cpu_wdata = 0;
    logic [3:0] cpu_be = 4'b1111;
    logic [31:0] cpu_rdata;

    logic accel_read = 0;
    logic accel_write = 0;
    logic [31:0] accel_addr = 0;
    logic [31:0] accel_wdata = 0;
    logic [3:0] accel_be = 4'b1111;
    logic [31:0] accel_rdata;

    always #5 clk = ~clk;

    dual_port_data_memory dut (.*);

    initial begin
        // Reset the memory.
        repeat (2) @(negedge clk);
        reset = 0;

        // CPU writes 20 at address 0x40.
        cpu_addr = 32'h40;
        cpu_wdata = 20;
        cpu_write = 1;
        @(negedge clk);
        cpu_write = 0;

        // Accelerator reads the same address.
        accel_addr = 32'h40;
        accel_read = 1;
        #1;

        if (accel_rdata !== 20)
            $fatal(1, "FAIL: accelerator did not read CPU data");

        accel_read = 0;

        // Accelerator writes 30 at address 0x60.
        accel_addr = 32'h60;
        accel_wdata = 30;
        accel_write = 1;
        @(negedge clk);
        accel_write = 0;

        // CPU reads the accelerator's value.
        cpu_addr = 32'h60;
        cpu_read = 1;
        #1;

        if (cpu_rdata !== 30)
            $fatal(1, "FAIL: CPU did not read accelerator data");

        $display("PASS: both ports access the same memory");
        $finish;
    end

endmodule
