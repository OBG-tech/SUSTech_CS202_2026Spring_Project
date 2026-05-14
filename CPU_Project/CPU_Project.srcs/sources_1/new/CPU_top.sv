module cpu_top(
    input wire clk,
    input wire rst_n,            // Active-low reset

    // Debug: CPU control
    input wire         cpu_halt,
    input wire         cpu_reset,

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

<<<<<<< HEAD
    // Debug: PC
    output wire [31:0] dbg_pc
=======
    assign opcode = instruction[6:0];
    assign rd = instruction[11:7];
    assign funct3 = instruction[14:12];
    assign rs1 = instruction[19:15];
    assign rs2 = instruction[24:20];
    assign funct7 = instruction[31:25];
IFetch u_ifetch(
    .clk    (clk),
    .rst    (rst),
    .branch (Branch),
    .zero   (zero),
    .imm    (imm_out),
    .inst   (instruction)
    );


ImmGen u_imm_gen(
    .inst(instruction),
    .imm(imm_out)
    );

Register u_register(
    .clk        (clk),
    .rst        (rst),
    .RegWrite   (RegWrite),
    .rs1        (rs1),
    .rs2        (rs2),
    .rd         (rd),
    .write_data (write_data),
    .reg_out1   (reg_out1),
    .reg_out2   (reg_out2)
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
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
        .RegWrite     (RegWrite),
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
    wire [31:0] pc_out, pc_plus4;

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
<<<<<<< HEAD
        .a        (alu_in1),
=======
        .a        (reg_out1),
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
        .b        (alu_in2),
        .alu_ctrl (alu_ctrl),
        .res      (alu_result),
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
    // 00 = PC+4, 01 = PC+imm (branch/JAL), 10 = JALR target
    wire [1:0] pc_sel;
    assign pc_sel = Jump                    ? 2'b01 :  // JAL: PC + imm
                    JumpReg                 ? 2'b10 :  // JALR: rs1 + imm
                    (Branch && branch_taken) ? 2'b01 : // Branch taken: PC + imm
                    2'b00;                              // Default: PC + 4

    // JALR target = rs1 + imm (computed by ALU since ALUSrc=1, ALUOp=00→ADD)
    wire [31:0] jalr_target = alu_result;

    // ============================================================
    // IFetch (PC + IMem)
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
        .cpu_halt      (cpu_halt),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data)
    );

    assign dbg_pc = pc_out;

    // ============================================================
    // Data Memory
    // ============================================================
    wire [31:0] mem_read_data;

    DataMem u_data_memory(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .MemWrite      (MemWrite),
        .addr          (alu_result),
        .writeData     (reg_out2),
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