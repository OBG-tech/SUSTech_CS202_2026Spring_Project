module cpu_top(
    input wire clk,
    input wire rst_n,            // Active-low reset

    // Debug: CPU control
    input wire         cpu_halt,
    input wire         cpu_reset,
    input wire         cpu_step,

    // Debug: register read
    input wire  [4:0]  dbg_reg_addr,
    output wire [31:0] dbg_reg_data,

    // Debug: instruction memory
    input wire         inst_dbg_en,
    input wire         inst_wr_en,
    input wire  [31:0] inst_dbg_addr,
    input wire  [31:0] inst_wr_data,
    output wire [31:0] inst_rd_data,

    // Debug: data memory
    input wire         dmem_dbg_en,
    input wire         dmem_wr_en,
    input wire  [31:0] dmem_dbg_addr,
    input wire  [31:0] dmem_wr_data,
    output wire [31:0] dmem_rd_data,

    // Debug: PC
    output wire [31:0] dbg_pc,

    //debug led
    output reg rst_led_debug,
    output wire imem_dbg_led

);

    // ============================================================
    // Internal reset: combine hardware reset and debug soft reset
    // ============================================================
    wire internal_rst_n = rst_n & ~cpu_reset;

    // ============================================================
    // Instruction decode fields
    // ============================================================
    wire [31:0] instruction;
    wire [6:0]  opcode = instruction[6:0];
    wire [4:0]  rd     = instruction[11:7];
    wire [2:0]  funct3 = instruction[14:12];
    wire [4:0]  rs1    = instruction[19:15];
    wire [4:0]  rs2    = instruction[24:20];
    wire [6:0]  funct7 = instruction[31:25];

    // ============================================================
    // Control signals
    // ============================================================
    wire        RegWrite, ALUSrc, ALUSrc1;
    wire        MemWrite, MemRead;
    wire        Branch, Jump, JumpReg;
    wire [1:0]  ALUOp, WBSel;

    Controller u_control(
        .opcode   (opcode),
        .RegWrite (RegWrite),
        .ALUSrc   (ALUSrc),
        .ALUSrc1  (ALUSrc1),
        .MemWrite (MemWrite),
        .MemRead  (MemRead),
        .Branch   (Branch),
        .Jump     (Jump),
        .JumpReg  (JumpReg),
        .ALUOp    (ALUOp),
        .WBSel    (WBSel)
    );

    assign rst_led_debug = internal_rst_n; // Light up LED when in reset

    // ============================================================
    // cpu_step synchronizer (CDC: 100MHz -> 25MHz cpu_clk)
    // 2-FF synchronizer prevents metastability
    // ============================================================
    reg cpu_step_sync;
    always @(negedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            cpu_step_sync <= 1'b0;
        end else begin
            cpu_step_sync <= cpu_step;
        end
    end

    // ============================================================
    // cpu_step gating: prevent state changes when CPU is frozen
    // Uses synchronized cpu_step to avoid setup/hold violations
    // ============================================================
    wire gated_RegWrite = RegWrite & cpu_step_sync;
    wire gated_MemWrite = MemWrite & cpu_step_sync;

    // ============================================================
    // Immediate generator
    // ============================================================
    wire [31:0] imm_out;

    ImmGen u_imm_gen(
        .inst (instruction),
        .imm  (imm_out)
    );

    // ============================================================
    // Register file
    // ============================================================
    wire [31:0] reg_out1, reg_out2;
    wire [31:0] write_data;

    Register u_register(
        .clk          (clk),
        .rst_n        (internal_rst_n),
        .RegWrite     (gated_RegWrite),
        .rs1          (rs1),
        .rs2          (rs2),
        .rd           (rd),
        .write_data   (write_data),
        .reg_out1     (reg_out1),
        .reg_out2     (reg_out2),
        .dbg_reg_addr (dbg_reg_addr),
        .dbg_reg_data (dbg_reg_data)
    );

    // ============================================================
    // ALU
    // ============================================================
    wire [3:0]  alu_ctrl;
    wire [31:0] alu_result;
    wire        zero;
    wire [31:0] pc_out, pc_plus4, pc_dbg;

    // ALU input 1 MUX: reg_out1 or PC (for AUIPC)
    wire [31:0] alu_in1 = ALUSrc1 ? pc_out : reg_out1;

    // ALU input 2 MUX: reg_out2 or immediate
    wire [31:0] alu_in2 = ALUSrc ? imm_out : reg_out2;

    ALUControl u_alu_control(
        .alu_op   (ALUOp),
        .funct3   (funct3),
        .funct7_5 (funct7[5]),
        .opcode_5 (opcode[5]),
        .alu_ctrl (alu_ctrl)
    );

    ALU u_alu(
        .a        (alu_in1),
        .b        (alu_in2),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        .zero     (zero)
    );

    // ============================================================
    // Branch condition logic
    // ============================================================
    reg branch_taken;
    always @(*) begin
        case (funct3)
            3'b000:  branch_taken = (reg_out1 == reg_out2);                        // BEQ
            3'b001:  branch_taken = (reg_out1 != reg_out2);                        // BNE
            3'b100:  branch_taken = ($signed(reg_out1) < $signed(reg_out2));       // BLT
            3'b101:  branch_taken = ($signed(reg_out1) >= $signed(reg_out2));      // BGE
            3'b110:  branch_taken = (reg_out1 < reg_out2);                         // BLTU
            3'b111:  branch_taken = (reg_out1 >= reg_out2);                        // BGEU
            default: branch_taken = 1'b0;
        endcase
    end

    // ============================================================
    // PC select logic
    // ============================================================
    wire [1:0] pc_sel;
    assign pc_sel = Jump                     ? 2'b01 :  // JAL: PC + imm
                    JumpReg                  ? 2'b10 :  // JALR: rs1 + imm
                    (Branch && branch_taken)  ? 2'b01 : // Branch taken
                    2'b00;                               // Default: PC + 4

    // JALR target = rs1 + imm (ALU: ALUSrc=1, ALUOp=00 -> ADD)
    wire [31:0] jalr_target = alu_result;

    // ============================================================
    // IFetch (PC + IMem)
    // Pass ~cpu_step as cpu_halt to IFetch
    // cpu_step=1 -> cpu_halt=0 -> PC updates
    // cpu_step=0 -> cpu_halt=1 -> PC frozen
    // ============================================================
    IFetch u_ifetch(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .pc_sel        (pc_sel),
        .imm           (imm_out),
        .jalr_target   (jalr_target),
        .inst          (instruction),
        .pc_out        (pc_out),
        .pc_plus4      (pc_plus4),
        .pc_dbg        (pc_dbg),
        .cpu_halt      (~cpu_step_sync),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),
        .dbg_inst_led  (imem_dbg_led)
    );

    assign dbg_pc = pc_dbg;

    // ============================================================
    // Data Memory
    // ============================================================
    wire [31:0] mem_read_data;

    DataMem u_data_memory(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .MemWrite      (gated_MemWrite),
        .addr          (alu_result),
        .writeData     (reg_out2),
        .load_funct3   (funct3),
        .readData      (mem_read_data),
        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (dmem_rd_data)
    );

    // ============================================================
    // Write-back MUX (4:1)
    // 00=ALU result, 01=Mem read, 10=PC+4, 11=Imm (LUI)
    // ============================================================
    assign write_data = (WBSel == 2'b00) ? alu_result    :
                        (WBSel == 2'b01) ? mem_read_data :
                        (WBSel == 2'b10) ? pc_plus4      :
                        imm_out;  // 2'b11: LUI

endmodule
