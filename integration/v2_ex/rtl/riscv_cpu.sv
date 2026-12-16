`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 15.08.2026 13:39:00
// Design Name: 
// Module Name: riscv_cpu
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

// Observability outputs exist so the design survives synthesis. With clk and
// reset as the only ports nothing inside is observable and Yosys correctly
// optimises the entire core away: a 0-cell netlist with exit status 0. The
// existing riscv_cpu_synth_top wrapper taps these signals hierarchically from
// the parent, which Vivado accepts and Yosys does not, so for the ASIC flow
// they are real ports instead. Everything that matters is in the cone of
// obs_wb_data: the accelerator result reaches it through the write-back mux,
// and both memory ports reach it through the load path.
//
// They add no logic except obs_pc_par's XOR, and the verification suites
// connect clk and reset by name, so leaving them unconnected changes nothing.
module riscv_cpu (
    input logic clk,
    input logic reset,

    output logic [31:0] obs_wb_data,
    output logic [4:0]  obs_wb_rd,
    output logic        obs_wb_en,
    output logic        obs_dmem_we,
    output logic [2:0]  obs_accel_state,
    output logic        obs_pc_par
);
    // Memory access size / operand-A select encodings.
    // Must match the encodings in control_unit.
    localparam logic [1:0]
        MEM_BYTE = 2'b00,
        MEM_HALF = 2'b01,
        MEM_WORD = 2'b10;

    localparam logic [1:0]
        ALU_A_RS1  = 2'b00,
        ALU_A_PC   = 2'b01,
        ALU_A_ZERO = 2'b10;

//hazard logic
logic load_use_hazard;
logic if_id_uses_rs1;
logic if_id_uses_rs2;

// valid bits
logic if_id_valid;
logic id_ex_valid;
logic ex_mem_valid;
logic mem_wb_valid;

    // ============================================================
    // IF STAGE SIGNALS
    // ============================================================

    logic [31:0] pc_value;
    logic [31:0] next_pc;
    logic [31:0] pc_plus_4;
    logic [31:0] instruction;


    // ============================================================
    // IF/ID PIPELINE REGISTER
    // ============================================================

    logic [31:0] if_id_pc;
    logic [31:0] if_id_instruction;


    // ============================================================
    // ID STAGE SIGNALS
    // ============================================================
    // jalr
    logic jalr;
    // Register addresses decoded from IF/ID instruction
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [4:0] rd;

    // Register file outputs
    logic [31:0] read_data_1;
    logic [31:0] read_data_2;

    // Immediate generator
    logic [31:0] immediate;
    logic [2:0]  imm_sel;

    // Decoder control outputs
    logic       reg_write;
    logic       alu_src;
    logic       mem_read;
    logic       mem_write;
    logic       mem_to_reg;
    logic       branch;
    logic       jump;
    logic [3:0] alu_control;
    logic [1:0] mem_size;
    logic       load_unsigned;
    logic [1:0] alu_a_sel;

    // Accelerator control
    logic accel_instr;
    logic id_ex_accel;                      // DOTACC occupies EX
    logic accel_cpu_hold, accel_ex_bubble;
    logic accel_start, accel_done;
    logic [31:0] accel_result;
    logic accel_commit_valid;
    logic [4:0] accel_commit_rd;
    logic [31:0] accel_commit_data;
    logic [2:0] accel_state_debug;
    logic accel_arg_fault;

    // Argument block fetch, driven by the controller onto data memory port A.
    logic        accel_arg_read;
    logic [31:0] accel_arg_addr;
    logic [31:0] accel_arg_rdata;
    logic [31:0] accel_a_base, accel_b_base, accel_n;



    // ============================================================
    // ID/EX PIPELINE REGISTER
    // ============================================================

    // Datapath
    logic [31:0] id_ex_pc;
    logic id_ex_jalr;
    logic [4:0]  id_ex_rs1;
    logic [4:0]  id_ex_rs2;
    logic [4:0]  id_ex_rd;
    logic [31:0] id_ex_rs1_data;
    logic [31:0] id_ex_rs2_data;
    logic [31:0] id_ex_immediate;
    logic [2:0]  id_ex_funct3;
    logic [1:0] id_ex_mem_size;
    logic id_ex_load_unsigned;
    logic [1:0] id_ex_alu_a_sel;
    logic [31:0] alu_operand_a;
    
    // Control
    logic        id_ex_reg_write;
    logic        id_ex_alu_src;
    logic        id_ex_mem_read;
    logic        id_ex_mem_write;
    logic        id_ex_mem_to_reg;
    logic        id_ex_branch;
    logic        id_ex_jal;

    logic [3:0]  id_ex_alu_control;


    // ============================================================
    // EX STAGE SIGNALS
    // ============================================================

    logic [31:0] alu_operand_b;
    logic [31:0] alu_result;

    logic [31:0] ex_branch_target;
    logic [31:0] ex_jump_target;
    logic [31:0] ex_jalr_target;
    logic        ex_branch_taken;

    logic [31:0] ex_pc_plus_4;


    // ============================================================
    // EX/MEM PIPELINE REGISTER
    // ============================================================

    // Datapath
    logic [31:0] ex_mem_alu_result;
    logic [31:0] ex_mem_rs2_data;
    logic [31:0] ex_mem_pc_plus_4;
    logic [4:0]  ex_mem_rd;
     logic [1:0] ex_mem_mem_size;
     logic ex_mem_load_unsigned;
    // MEM/WB control information
    logic        ex_mem_reg_write;
    logic        ex_mem_mem_read;
    logic        ex_mem_mem_write;
    logic        ex_mem_mem_to_reg;
    logic        ex_mem_jump;


    // ============================================================
    // MEM STAGE SIGNALS
    // ============================================================

    logic [31:0] mem_read_data;
    logic [31:0] load_data_processed;

    // ============================================================
    // MEM/WB PIPELINE REGISTER
    // ============================================================

    logic [31:0] mem_wb_mem_read_data;
    logic [31:0] mem_wb_alu_result;
    logic [31:0] mem_wb_pc_plus_4;
    logic [4:0]  mem_wb_rd;

    logic        mem_wb_reg_write;
    logic        mem_wb_mem_to_reg;
    logic        mem_wb_jump;


    // ============================================================
    // WB STAGE SIGNALS
    // ============================================================

    logic [31:0] write_data;

    // flushing for branch instructions
    logic control_flush;
    
    // ============================================================
    // IF STAGE
    // ============================================================

    assign pc_plus_4 = pc_value + 32'd4;


    program_counter pc_inst (
        .clk     (clk),
        .reset   (reset),
        .next_pc (next_pc),
        .pc      (pc_value)
    );


    instruction_memory imem_inst (
        .address     (pc_value),
        .instruction (instruction)
    );


    // ------------------------------------------------------------
    // Next-PC selection
    //
    // Branch and JAL are resolved in EX, therefore next_pc must use
    // EX-stage branch/jump information rather than live ID signals.
    // ------------------------------------------------------------

  always_comb begin

    if (id_ex_valid && id_ex_jalr)
        next_pc = ex_jalr_target;

    else if (id_ex_valid && id_ex_jal)
        next_pc = ex_jump_target;

    else if (id_ex_valid && ex_branch_taken)
        next_pc = ex_branch_target;

    else if (load_use_hazard || accel_cpu_hold)
        next_pc = pc_value;

    else
        next_pc = pc_plus_4;

end


    // ============================================================
    // IF/ID PIPELINE REGISTER 
    // ============================================================

    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin
            if_id_valid <= 1'b0;
            if_id_pc          <= 32'b0;
            if_id_instruction <= 32'b0;
        end

        else if (control_flush) begin
            if_id_valid       <= 1'b0;
            if_id_pc          <= 32'b0;
            if_id_instruction <= 32'b0;
        end

        else if (load_use_hazard || accel_cpu_hold) begin
            if_id_valid       <= if_id_valid;
            if_id_pc          <= if_id_pc;
            if_id_instruction <= if_id_instruction;
        end

       else begin

         if_id_valid       <= 1'b1;
         if_id_pc          <= pc_value;
         if_id_instruction <= instruction;

 end

end
    // ============================================================
    // ID STAGE
    // ============================================================

    // Decode register addresses from the instruction currently
    // stored in the IF/ID pipeline register.

    assign rs1 = if_id_instruction[19:15];
    assign rs2 = if_id_instruction[24:20];
    assign rd  = if_id_instruction[11:7];


    control_unit control_inst (
        .opcode      (if_id_instruction[6:0]),
        .funct3      (if_id_instruction[14:12]),
        .funct7      (if_id_instruction[31:25]),
        .mem_size      (mem_size),
        .load_unsigned (load_unsigned),
        .alu_a_sel     (alu_a_sel),
        .jump        (jump),
        .jalr        (jalr),
        .imm_sel     (imm_sel),

        .reg_write   (reg_write),
        .alu_src     (alu_src),

        .mem_read    (mem_read),
        .mem_write   (mem_write),

        .branch      (branch),
        .mem_to_reg  (mem_to_reg),

        .alu_control (alu_control),
        .accel_instr (accel_instr)
    );

    // DOTACC is detected in EX, not ID. By the time an instruction reaches EX
    // every older branch has already resolved and flushed, so no !control_flush
    // guard is needed here. The operands are the forwarded EX values.
    accel_ex_controller #(.DMEM_BYTES(1024)) accel_ctrl_inst (
        .clk          (clk),
        .reset        (reset),
        .custom_valid (id_ex_valid && id_ex_accel),
        .custom_rd    (id_ex_rd),
        .arg_ptr      (forwarded_rs1_data),
        .elem_count   (forwarded_rs2_data),
        .older_mem_busy(ex_mem_valid),
        .older_wb_busy (mem_wb_valid),
        .arg_read     (accel_arg_read),
        .arg_addr     (accel_arg_addr),
        .arg_rdata    (accel_arg_rdata),
        .accel_start  (accel_start),
        .accel_a_base (accel_a_base),
        .accel_b_base (accel_b_base),
        .accel_n      (accel_n),
        .accel_done   (accel_done),
        .accel_result (accel_result),
        .cpu_hold     (accel_cpu_hold),
        .ex_bubble    (accel_ex_bubble),
        .commit_valid(accel_commit_valid),
        .commit_rd   (accel_commit_rd),
        .commit_data (accel_commit_data),
        .arg_fault   (accel_arg_fault),
        .state_debug (accel_state_debug)
    );

    logic regfile_write_enable;
    assign regfile_write_enable =
        (mem_wb_valid && mem_wb_reg_write) || accel_commit_valid;
    
    register_file regfile_inst (
        .clk          (clk),
        .reset        (reset),

        // ID-stage read ports
        .read_addr_1  (rs1),
        .read_addr_2  (rs2),

        // WB-stage write port
        .write_addr   (accel_commit_valid ? accel_commit_rd : mem_wb_rd),
        .write_data   (accel_commit_valid ? accel_commit_data : write_data),
        .write_enable (regfile_write_enable),

        .read_data_1  (read_data_1),
        .read_data_2  (read_data_2)
    );


    immediate_generator imm_gen_inst (
        .instruction (if_id_instruction),
        .imm_sel     (imm_sel),
        .immediate   (immediate)
    );


    // ============================================================
    // ID/EX PIPELINE REGISTER
    // ============================================================

    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin

            id_ex_pc          <= 32'b0;
            id_ex_valid <= 1'b0;
            id_ex_rs1         <= 5'b0;
            id_ex_rs2         <= 5'b0;
            id_ex_rd          <= 5'b0;

            id_ex_rs1_data    <= 32'b0;
            id_ex_rs2_data    <= 32'b0;
            id_ex_immediate   <= 32'b0;

            id_ex_funct3      <= 3'b0;

            id_ex_reg_write   <= 1'b0;
            id_ex_alu_src     <= 1'b0;
            id_ex_mem_read    <= 1'b0;
            id_ex_mem_write   <= 1'b0;
            id_ex_mem_to_reg  <= 1'b0;
            id_ex_branch      <= 1'b0;
            id_ex_jal         <= 1'b0;
            id_ex_jalr        <= 1'b0;
            
            id_ex_alu_control <= 4'b0;
            id_ex_mem_size      <= MEM_WORD;
            id_ex_load_unsigned <= 1'b0;
            id_ex_alu_a_sel <= ALU_A_RS1;
            id_ex_accel       <= 1'b0;
            

        end
        else if (control_flush) begin

    id_ex_valid       <= 1'b0;

    id_ex_pc          <= 32'b0;
    id_ex_rs1         <= 5'b0;
    id_ex_rs2         <= 5'b0;
    id_ex_rd          <= 5'b0;

    id_ex_rs1_data    <= 32'b0;
    id_ex_rs2_data    <= 32'b0;
    id_ex_immediate   <= 32'b0;

    id_ex_funct3      <= 3'b0;

    id_ex_reg_write   <= 1'b0;
    id_ex_alu_src     <= 1'b0;
    id_ex_mem_read    <= 1'b0;
    id_ex_mem_write   <= 1'b0;
    id_ex_mem_to_reg  <= 1'b0;
    id_ex_branch      <= 1'b0;
    id_ex_jal         <= 1'b0;
    id_ex_jalr        <= 1'b0;

    id_ex_alu_control <= 4'b0;
    id_ex_mem_size      <= MEM_WORD;
    id_ex_load_unsigned <= 1'b0;
    id_ex_alu_a_sel <= ALU_A_RS1;
    id_ex_accel       <= 1'b0;
end

        // DOTACC blocks in EX, so ID/EX is frozen rather than bubbled while
        // the accelerator runs. Bubbling it here would clear id_ex_valid and
        // with it custom_valid, and the controller would lose the instruction
        // it is working on.
        else if (accel_cpu_hold) begin
            // hold every ID/EX field
        end

        else if (load_use_hazard) begin

    id_ex_valid       <= 1'b0;

    id_ex_pc          <= 32'b0;
    id_ex_rs1         <= 5'b0;
    id_ex_rs2         <= 5'b0;
    id_ex_rd          <= 5'b0;

    id_ex_rs1_data    <= 32'b0;
    id_ex_rs2_data    <= 32'b0;
    id_ex_immediate   <= 32'b0;

    id_ex_funct3      <= 3'b0;

    id_ex_reg_write   <= 1'b0;
    id_ex_alu_src     <= 1'b0;
    id_ex_mem_read    <= 1'b0;
    id_ex_mem_write   <= 1'b0;
    id_ex_mem_to_reg  <= 1'b0;
    id_ex_branch      <= 1'b0;
    id_ex_jal         <= 1'b0;
    id_ex_jalr        <= 1'b0;
    id_ex_alu_control <= 4'b0;
    id_ex_mem_size      <= MEM_WORD;
    id_ex_load_unsigned <= 1'b0;
    id_ex_alu_a_sel <= ALU_A_RS1;
    id_ex_accel       <= 1'b0;
end

        else begin
            id_ex_valid <= if_id_valid;
            id_ex_pc          <= if_id_pc;
            id_ex_rs1         <= rs1;
            id_ex_rs2         <= rs2;
            id_ex_rd          <= rd;

            id_ex_rs1_data    <= read_data_1;
            id_ex_rs2_data    <= read_data_2;
            id_ex_immediate   <= immediate;

            id_ex_funct3      <= if_id_instruction[14:12];

            id_ex_reg_write   <= reg_write;
            id_ex_alu_src     <= alu_src;

            id_ex_mem_read    <= mem_read;
            id_ex_mem_write   <= mem_write;
            id_ex_mem_to_reg  <= mem_to_reg;

            id_ex_branch      <= branch;
            id_ex_jal         <= jump;
            id_ex_jalr        <= jalr;
            id_ex_alu_control <= alu_control;
            id_ex_load_unsigned <= load_unsigned;
            id_ex_mem_size      <= mem_size;
             id_ex_alu_a_sel <= alu_a_sel;
            id_ex_accel       <= accel_instr && if_id_valid;

        end

    end


    // ============================================================
    // EX STAGE
    // ============================================================

   //00 = use normal ID/EX register value
   //10 = take newer value from EX/MEM
   //01 = take value from MEM/WB
   logic [1:0] forward_a;
   logic [1:0] forward_b;
   logic [31:0] forwarded_rs1_data;
   logic [31:0] forwarded_rs2_data;

   assign ex_jalr_target =
       (forwarded_rs1_data + id_ex_immediate) & 32'hFFFFFFFE;
       
       always_comb begin
    case (id_ex_alu_a_sel)

        ALU_A_RS1:
            alu_operand_a = forwarded_rs1_data;

        ALU_A_PC:
            alu_operand_a = id_ex_pc;

        ALU_A_ZERO:
            alu_operand_a = 32'b0;

        default:
            alu_operand_a = forwarded_rs1_data;

    endcase
end
    
   
    // ALU source-B mux
    assign alu_operand_b = id_ex_alu_src ? id_ex_immediate : forwarded_rs2_data;


    alu alu_inst (
        .operand_a(alu_operand_a),
        .operand_b   (alu_operand_b),
        .alu_control (id_ex_alu_control),
        .result      (alu_result)
    );


    // Branch comparison is performed using the operands belonging
    // to the instruction currently in EX.

    branch_unit branch_inst (
        .branch       (id_ex_branch),
        .funct3       (id_ex_funct3),
        .operand_a (forwarded_rs1_data),
        .operand_b (forwarded_rs2_data),
        .branch_taken (ex_branch_taken)
    );


    // Branch/JAL targets use the PC and immediate belonging to the
    // instruction currently in EX.

    assign ex_branch_target = id_ex_pc + id_ex_immediate;
    assign ex_jump_target   = id_ex_pc + id_ex_immediate;

    // JAL writes the address of the instruction following the JAL.
    assign ex_pc_plus_4 = id_ex_pc + 32'd4;

    
   always_comb begin
    forward_a = 2'b00;
    forward_b = 2'b00;

    if (ex_mem_valid && ex_mem_reg_write && (ex_mem_rd != 5'd0) &&(ex_mem_rd == id_ex_rs1))
        forward_a = 2'b10;
    else if (mem_wb_valid && mem_wb_reg_write && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs1)) begin
        forward_a = 2'b01;

    end

    if (ex_mem_valid && ex_mem_reg_write && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs2))
        forward_b = 2'b10;
    else if (mem_wb_valid && mem_wb_reg_write && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs2)) begin
        forward_b = 2'b01;

end
end

always_comb begin

    case (forward_a)
        2'b10:   forwarded_rs1_data = ex_mem_alu_result;
        2'b01:   forwarded_rs1_data = write_data;
        default: forwarded_rs1_data = id_ex_rs1_data;
    endcase

    case (forward_b)
        2'b10:   forwarded_rs2_data = ex_mem_alu_result;
        2'b01:   forwarded_rs2_data = write_data;
        default: forwarded_rs2_data = id_ex_rs2_data;
    endcase

end
    // ============================================================
    // EX/MEM PIPELINE REGISTER
    // ============================================================
    
    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin
            ex_mem_valid <= 1'b0;
            ex_mem_alu_result <= 32'b0;
            ex_mem_rs2_data   <= 32'b0;
            ex_mem_pc_plus_4  <= 32'b0;
            ex_mem_rd         <= 5'b0;

            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_read   <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
            ex_mem_mem_to_reg <= 1'b0;
            ex_mem_jump       <= 1'b0;
            ex_mem_mem_size      <= MEM_WORD;
            ex_mem_load_unsigned <= 1'b0;

        end

        // While DOTACC is held in EX it must not propagate into EX/MEM. If it
        // did, ex_mem_valid would stay high and the controller's drain, which
        // waits on exactly that signal, would never release. Older instructions
        // already in EX/MEM still complete; only the input is killed.
        else if (accel_ex_bubble) begin
            ex_mem_valid      <= 1'b0;
            ex_mem_reg_write  <= 1'b0;
            ex_mem_mem_read   <= 1'b0;
            ex_mem_mem_write  <= 1'b0;
        end

        else begin
            ex_mem_mem_size <= id_ex_mem_size;
            ex_mem_load_unsigned <= id_ex_load_unsigned;
            ex_mem_valid <= id_ex_valid;
            ex_mem_alu_result <= alu_result;
            ex_mem_rs2_data <= forwarded_rs2_data;
            ex_mem_pc_plus_4  <= ex_pc_plus_4;
            ex_mem_rd         <= id_ex_rd;

            ex_mem_reg_write  <= id_ex_reg_write;

            ex_mem_mem_read   <= id_ex_mem_read;
            ex_mem_mem_write  <= id_ex_mem_write;

            ex_mem_mem_to_reg <= id_ex_mem_to_reg;
            ex_mem_jump       <= id_ex_jal || id_ex_jalr;

        end

    end

    //branch-flushing younger instructions
    assign control_flush =
        id_ex_valid &&
        (id_ex_jal || id_ex_jalr || ex_branch_taken);
     
    // ============================================================
    // MEM STAGE
    // ============================================================
    logic data_mem_write_enable;
    logic [3:0]  store_byte_enable;
    logic [31:0] store_write_data;
    
    
    always_comb begin
    store_byte_enable = 4'b0000;
    store_write_data  = ex_mem_rs2_data;

    case (ex_mem_mem_size)

        MEM_BYTE: begin
            case (ex_mem_alu_result[1:0])
                2'b00: begin
                    store_byte_enable = 4'b0001;
                    store_write_data  = {24'b0, ex_mem_rs2_data[7:0]};
                end

                2'b01: begin
                    store_byte_enable = 4'b0010;
                    store_write_data  = {16'b0, ex_mem_rs2_data[7:0], 8'b0};
                end

                2'b10: begin
                    store_byte_enable = 4'b0100;
                    store_write_data  = {8'b0, ex_mem_rs2_data[7:0], 16'b0};
                end

                2'b11: begin
                    store_byte_enable = 4'b1000;
                    store_write_data  = {ex_mem_rs2_data[7:0], 24'b0};
                end
            endcase
        end

        MEM_HALF: begin
            if (ex_mem_alu_result[1] == 1'b0) begin
                store_byte_enable = 4'b0011;
                store_write_data  = {16'b0, ex_mem_rs2_data[15:0]};
            end
            else begin
                store_byte_enable = 4'b1100;
                store_write_data  = {ex_mem_rs2_data[15:0], 16'b0};
            end
        end

        MEM_WORD: begin
            store_byte_enable = 4'b1111;
            store_write_data  = ex_mem_rs2_data;
        end

        default: begin
            store_byte_enable = 4'b0000;
            store_write_data  = ex_mem_rs2_data;
        end

    endcase
end
    // The scratchpad is gone. The CPU and the accelerator now share one
    // dual-port data memory: the CPU owns port A, the accelerator owns port B
    // through the adapter verified in Stage A. Port A is combinational, which
    // the MEM stage needs; port B is registered at a fixed one-cycle latency,
    // which the accelerator needs because it ignores M_DataRdy.
    assign data_mem_write_enable = ex_mem_valid && ex_mem_mem_write;

    // Port A is shared between MEM-stage accesses and the controller's
    // argument-block fetch. They cannot collide: the fetch only happens while
    // the CPU is held with EX/MEM bubbled, so ex_mem_valid is low.
    logic        dmem_cpu_read;
    logic [31:0] dmem_cpu_addr;

    assign dmem_cpu_read = accel_arg_read || (ex_mem_valid && ex_mem_mem_read);
    assign dmem_cpu_addr = accel_arg_read ? accel_arg_addr : ex_mem_alu_result;

    wire [31:0] dmem_cpu_rdata;
    assign mem_read_data   = dmem_cpu_rdata;
    assign accel_arg_rdata = dmem_cpu_rdata;

    // Accelerator side of the memory, driven by the adapter.
    wire        accel_mem_read, accel_mem_write;
    wire [31:0] accel_mem_addr, accel_mem_wdata, accel_mem_rdata;
    wire [3:0]  accel_mem_be;

    // Bambu's single external channel.
    wire        bambu_oe, bambu_we;
    wire [31:0] bambu_addr, bambu_wdata, bambu_rdata;
    wire [5:0]  bambu_size;
    wire        bambu_datardy;
    wire        accel_range_error;

    dual_port_data_memory #(.WORDS(256)) dmem_inst (
        .clk        (clk),
`ifdef DMEM_SIM_CLEAR_ON_RESET
        .reset      (reset),
`endif
        .cpu_read   (dmem_cpu_read),
        .cpu_write  (data_mem_write_enable),
        .cpu_addr   (dmem_cpu_addr),
        .cpu_wdata  (store_write_data),
        .cpu_be     (store_byte_enable),
        .cpu_rdata  (dmem_cpu_rdata),
        .accel_read (accel_mem_read),
        .accel_write(accel_mem_write),
        .accel_addr (accel_mem_addr),
        .accel_wdata(accel_mem_wdata),
        .accel_be   (accel_mem_be),
        .accel_rdata(accel_mem_rdata)
    );

    bambu_mem_adapter #(
        .ACCEL_ADDR_BASE(32'h0000_0000),
        .WORDS          (256)
    ) accel_adapter_inst (
        .clk        (clk),
        .reset      (reset),
        .mout_oe    (bambu_oe),
        .mout_we    (bambu_we),
        .mout_addr  (bambu_addr),
        .mout_wdata (bambu_wdata),
        .mout_size  (bambu_size),
        .m_rdata    (bambu_rdata),
        .m_datardy  (bambu_datardy),
        .accel_read (accel_mem_read),
        .accel_write(accel_mem_write),
        .accel_addr (accel_mem_addr),
        .accel_wdata(accel_mem_wdata),
        .accel_be   (accel_mem_be),
        .accel_rdata(accel_mem_rdata),
        .range_error(accel_range_error)
    );

    // Generated accelerator: active-low reset, and the base addresses and
    // element count all come from the controller rather than from the register
    // read ports. M_DataRdy is driven by the adapter from a real access, not
    // tied to a constant.
    dot_product bambu_inst (
        .clock(clk),
        .reset(~reset),
        .start_port(accel_start),
        .a(accel_a_base),
        .b(accel_b_base),
        .n(accel_n),
        .done_port(accel_done),
        .return_port(accel_result),
        .Mout_addr_ram(bambu_addr),
        .Mout_Wdata_ram(bambu_wdata),
        .M_Rdata_ram(bambu_rdata),
        .Mout_oe_ram(bambu_oe),
        .Mout_we_ram(bambu_we),
        .Mout_data_ram_size(bambu_size),
        .M_DataRdy(bambu_datardy)
    );
always_comb begin
    load_data_processed = mem_read_data;

    case (ex_mem_mem_size)

        MEM_BYTE: begin
            case (ex_mem_alu_result[1:0])
                2'b00: begin
                    if (ex_mem_load_unsigned)
                        load_data_processed = {24'b0, mem_read_data[7:0]};
                    else
                        load_data_processed = {{24{mem_read_data[7]}},
                                               mem_read_data[7:0]};
                end

                2'b01: begin
                    if (ex_mem_load_unsigned)
                        load_data_processed = {24'b0, mem_read_data[15:8]};
                    else
                        load_data_processed = {{24{mem_read_data[15]}},
                                               mem_read_data[15:8]};
                end

                2'b10: begin
                    if (ex_mem_load_unsigned)
                        load_data_processed = {24'b0, mem_read_data[23:16]};
                    else
                        load_data_processed = {{24{mem_read_data[23]}},
                                               mem_read_data[23:16]};
                end

                2'b11: begin
                    if (ex_mem_load_unsigned)
                        load_data_processed = {24'b0, mem_read_data[31:24]};
                    else
                        load_data_processed = {{24{mem_read_data[31]}},
                                               mem_read_data[31:24]};
                end
            endcase
        end

        MEM_HALF: begin
            if (ex_mem_alu_result[1] == 1'b0) begin
                if (ex_mem_load_unsigned)
                    load_data_processed = {16'b0, mem_read_data[15:0]};
                else
                    load_data_processed = {{16{mem_read_data[15]}},
                                           mem_read_data[15:0]};
            end
            else begin
                if (ex_mem_load_unsigned)
                    load_data_processed = {16'b0, mem_read_data[31:16]};
                else
                    load_data_processed = {{16{mem_read_data[31]}},
                                           mem_read_data[31:16]};
            end
        end

        MEM_WORD: begin
            load_data_processed = mem_read_data;
        end

        default: begin
            load_data_processed = mem_read_data;
        end

    endcase
end

    // ============================================================
    // MEM/WB PIPELINE REGISTER
    // ============================================================

    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin
            mem_wb_valid <= 1'b0;
            mem_wb_mem_read_data <= 32'b0;
            mem_wb_alu_result    <= 32'b0;
            mem_wb_pc_plus_4     <= 32'b0;
            mem_wb_rd            <= 5'b0;

            mem_wb_reg_write     <= 1'b0;
            mem_wb_mem_to_reg    <= 1'b0;
            mem_wb_jump          <= 1'b0;

        end


        else begin
            mem_wb_valid <= ex_mem_valid;
            mem_wb_mem_read_data <= load_data_processed;
            mem_wb_alu_result    <= ex_mem_alu_result;
            mem_wb_pc_plus_4     <= ex_mem_pc_plus_4;
            mem_wb_rd            <= ex_mem_rd;

            mem_wb_reg_write     <= ex_mem_reg_write;
            mem_wb_mem_to_reg    <= ex_mem_mem_to_reg;
            mem_wb_jump          <= ex_mem_jump;

        end

    end


    // ============================================================
    // WB STAGE
    // ============================================================

    // Write-back source selection:
    //
    // JAL/JALR   -> PC + 4
    // LW          -> Data Memory
    // Arithmetic  -> ALU result

    always_comb begin

        if (mem_wb_jump)
            write_data = mem_wb_pc_plus_4;

        else if (mem_wb_mem_to_reg)
            write_data = mem_wb_mem_read_data;

        else
            write_data = mem_wb_alu_result;

    end


always_comb begin

    if_id_uses_rs1 = 1'b0;
    if_id_uses_rs2 = 1'b0;

    case (if_id_instruction[6:0])

        7'b0110011: begin       // R-type
            if_id_uses_rs1 = 1'b1;
            if_id_uses_rs2 = 1'b1;
        end

        // Custom DOTACC instruction
         7'b0001011: begin
           if (if_id_instruction[14:12] == 3'b000 &&
           if_id_instruction[31:25] == 7'b0000000) begin
           if_id_uses_rs1 = 1'b1;
           if_id_uses_rs2 = 1'b1;
         end
     end

        7'b0010011: begin       // I-type arithmetic e.g. ADDI
            if_id_uses_rs1 = 1'b1;
        end

        7'b0000011: begin       // LOAD
            if_id_uses_rs1 = 1'b1;
        end

        7'b0100011: begin       // STORE
            if_id_uses_rs1 = 1'b1;
            if_id_uses_rs2 = 1'b1;
        end

        7'b1100011: begin       // BRANCH
            if_id_uses_rs1 = 1'b1;
            if_id_uses_rs2 = 1'b1;
        end

        7'b1100111: begin       // JALR
            if_id_uses_rs1 = 1'b1;
        end

        default: begin
            if_id_uses_rs1 = 1'b0;
            if_id_uses_rs2 = 1'b0;
        end

    endcase

end

always_comb begin

    load_use_hazard = 1'b0;

    if (id_ex_valid && id_ex_mem_read && (id_ex_rd != 5'd0) && if_id_valid && (
            (if_id_uses_rs1 && (id_ex_rd == rs1)) ||
            (if_id_uses_rs2 && (id_ex_rd == rs2))
        ))
         begin
        load_use_hazard = 1'b1;
    end

        
end

    // ============================================================
    // PERFORMANCE COUNTERS (non-architectural instrumentation)
    // ============================================================
    //
    // Debug/measurement only. These four counters are pure SINKS: every
    // signal below is read, none is driven back into the datapath or the
    // control logic. Nothing here feeds PC selection, the hazard unit, the
    // forwarding muxes, the flush term or any pipeline-register enable, so
    // the machine's timing and architectural behaviour are bit-identical
    // with or without this block.
    //
    // They are not CSRs. There is no cycle/instret CSR read path in this
    // core, and adding one would be an architectural change; the counters
    // are instead read hierarchically from the testbench
    // (e.g. dut.cycle_count). That keeps the module's port list - and
    // therefore riscv_cpu_synth_top and every existing suite - untouched.
    //
    // The translate_off guard keeps them out of synthesis entirely, so the
    // previously reported LUT/FF/timing numbers remain numbers about the
    // core as synthesised. Simulators ignore the pragma and see the block.
    //
    // Reset style follows this module's own pipeline registers:
    // asynchronous, active high.
    //
    // Counter semantics
    // -----------------
    //   cycle_count   every clock edge with reset deasserted, with nothing
    //                 subtracted: fill, stalls, bubbles, wrong-path cycles,
    //                 flush shadows and drain all count.
    //   instret_count one per cycle in which a VALID entry occupies MEM/WB.
    //                 mem_wb_valid is the retirement condition, not
    //                 mem_wb_reg_write: stores and branches retire without
    //                 writing a register and must still be counted, while
    //                 bubbles and flushed wrong-path entries must not.
    //                 The valid bit qualifies for exactly one cycle per
    //                 instruction - it advances one stage per edge and
    //                 EX/MEM and MEM/WB have no stall path - so no
    //                 instruction can be double-counted.
    //   stall_count   STALL CYCLES, not stall events: it samples the same
    //                 load_use_hazard that freezes the PC and IF/ID, so an
    //                 n-cycle stall contributes n.
    //   flush_count   control-flow REDIRECT EVENTS: cycles in which
    //                 control_flush asserts. Since control_flush requires
    //                 id_ex_valid, and the flush clears id_ex_valid on the
    //                 next edge, it cannot assert on two consecutive cycles
    //                 for one redirect. A not-taken branch never asserts it.
    //                 This is the number of redirects, NOT the number of
    //                 discarded instructions and NOT the number of lost
    //                 cycles; converting between them is the analysis's job,
    //                 not the hardware's, so nothing is scaled here.

    // synthesis translate_off
    logic [63:0] cycle_count;
    logic [63:0] instret_count;
    logic [63:0] stall_count;
    logic [63:0] flush_count;

    always_ff @(posedge clk or posedge reset) begin

        if (reset) begin
            cycle_count   <= 64'd0;
            instret_count <= 64'd0;
            stall_count   <= 64'd0;
            flush_count   <= 64'd0;
        end

        else begin

            cycle_count <= cycle_count + 64'd1;

            if (mem_wb_valid)
                instret_count <= instret_count + 64'd1;

            if (load_use_hazard)
                stall_count <= stall_count + 64'd1;

            if (control_flush)
                flush_count <= flush_count + 64'd1;

        end

    end
    // synthesis translate_on

    assign obs_wb_data     = accel_commit_valid ? accel_commit_data : write_data;
    assign obs_wb_rd       = accel_commit_valid ? accel_commit_rd : mem_wb_rd;
    assign obs_wb_en       = regfile_write_enable;
    assign obs_dmem_we     = data_mem_write_enable;
    assign obs_accel_state = accel_state_debug;
    assign obs_pc_par      = ^pc_value;

endmodule
