
`timescale 1ns/1ps

module accel_blocking_controller (
    input  logic        clk,
    input  logic        reset,

    // From the RV32I instruction decoder / pipeline
    input  logic        custom_valid,
    input  logic [4:0]  custom_rd,
    input  logic        older_busy,

    // From Bambu
    input  logic        accel_done,
    input  logic [31:0] accel_result,

    // To RV32I pipeline control
    output logic        cpu_hold,
    output logic        cpu_bubble,

    // To Bambu
    output logic        accel_start,

    // To CPU register writeback
    output logic        commit_valid,
    output logic [4:0]  commit_rd,
    output logic [31:0] commit_data,

    // For simulation / debugging
    output logic [2:0]  state_debug
);

    localparam logic [2:0]
        S_IDLE   = 3'd0,
        S_DRAIN  = 3'd1,
        S_LAUNCH = 3'd2,
        S_WAIT   = 3'd3,
        S_COMMIT = 3'd4;

    logic [2:0] state;
    logic [2:0] next_state;

    logic [4:0]  saved_rd;
    logic [31:0] saved_result;

    // ---------------------------------------------
    // 1. State register and saved transaction data
    // ---------------------------------------------

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state        <= S_IDLE;
            saved_rd     <= 5'd0;
            saved_result <= 32'd0;
        end
        else begin
            state <= next_state;

            // Remember where the final answer must go.
            if (state == S_IDLE && custom_valid)
                saved_rd <= custom_rd;

            // Capture Bambu's answer on completion.
            if (state == S_WAIT && accel_done)
                saved_result <= accel_result;
        end
    end

    // ---------------------------------------------
    // 2. Next-state logic
    // ---------------------------------------------

    always_comb begin
        next_state = state;

        case (state)

            S_IDLE: begin
                if (custom_valid)
                    next_state = S_DRAIN;
            end

            S_DRAIN: begin
                if (!older_busy)
                    next_state = S_LAUNCH;
            end

            S_LAUNCH: begin
                next_state = S_WAIT;
            end

            S_WAIT: begin
                if (accel_done)
                    next_state = S_COMMIT;
            end

            S_COMMIT: begin
                next_state = S_IDLE;
            end

            default: begin
                next_state = S_IDLE;
            end

        endcase
    end

    // ---------------------------------------------
    // 3. Control outputs
    // ---------------------------------------------

    always_comb begin
        cpu_hold    = 1'b0;
        cpu_bubble  = 1'b0;
        accel_start = 1'b0;
        commit_valid = 1'b0;

        case (state)

            S_IDLE: begin
                if (custom_valid) begin
                    cpu_hold   = 1'b1;
                    cpu_bubble = 1'b1;
                end
            end

            S_DRAIN: begin
                cpu_hold   = 1'b1;
                cpu_bubble = 1'b1;
            end

            S_LAUNCH: begin
                cpu_hold    = 1'b1;
                cpu_bubble  = 1'b1;
                accel_start = 1'b1;
            end

            S_WAIT: begin
                cpu_hold   = 1'b1;
                cpu_bubble = 1'b1;
            end

            S_COMMIT: begin
                // Advance past DOTACC, but do not execute
                // DOTACC as an ordinary CPU instruction.
                cpu_hold     = 1'b0;
                cpu_bubble   = 1'b1;
                commit_valid = 1'b1;
            end

            default: begin
                cpu_hold   = 1'b0;
                cpu_bubble = 1'b0;
            end

        endcase
    end

    assign commit_rd   = saved_rd;
    assign commit_data = saved_result;
    assign state_debug = state;

endmodule
