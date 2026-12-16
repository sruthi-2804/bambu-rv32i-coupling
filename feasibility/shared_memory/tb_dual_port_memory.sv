`timescale 1ns/1ps

// Smoke test: the CPU and the accelerator see each other's writes through the
// shared array. Directed coverage of byte enables, latency, collisions and
// range checking lives in tb_shared_memory.sv.
//
// Updated for the V2 memory: port B now returns read data one cycle after the
// address instead of combinationally, and the array is no longer reset, so the
// test writes every location it reads.

module tb_dual_port_memory;

    logic clk = 0;

    logic cpu_read = 0;
    logic cpu_write = 0;
    logic [31:0] cpu_addr = 0;
    logic [31:0] cpu_wdata = 0;
    logic [3:0] cpu_be = 4'b1111;
    wire [31:0] cpu_rdata;

    logic accel_read = 0;
    logic accel_write = 0;
    logic [31:0] accel_addr = 0;
    logic [31:0] accel_wdata = 0;
    logic [3:0] accel_be = 4'b1111;
    wire [31:0] accel_rdata;

    always #5 clk = ~clk;

    dual_port_data_memory dut (.*);

    initial begin
        @(negedge clk);

        // CPU writes 20 at address 0x40.
        cpu_addr = 32'h40;
        cpu_wdata = 20;
        cpu_write = 1;
        @(negedge clk);
        cpu_write = 0;

        // Accelerator reads the same address; data arrives on the next edge.
        accel_addr = 32'h40;
        accel_read = 1;
        @(negedge clk);
        accel_read = 0;

        if (accel_rdata !== 20)
            $fatal(1, "FAIL: accelerator did not read CPU data (got %0d)", accel_rdata);

        // Accelerator writes 30 at address 0x60.
        accel_addr = 32'h60;
        accel_wdata = 30;
        accel_write = 1;
        @(negedge clk);
        accel_write = 0;

        // CPU reads the accelerator's value; port A is combinational.
        cpu_addr = 32'h60;
        cpu_read = 1;
        #1;

        if (cpu_rdata !== 30)
            $fatal(1, "FAIL: CPU did not read accelerator data (got %0d)", cpu_rdata);

        $display("PASS: both ports access the same memory");
        $finish;
    end

endmodule
