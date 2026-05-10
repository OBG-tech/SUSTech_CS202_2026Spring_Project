module cpu_top(
    input wire clk,
    input wire rst,
    input wire rx,
    output reg tx
    );

    logic [31:0] pc_out;
    logic [31:0] pc_in;
    logic [31:0] imm_out;
    logic [6:0] opcode; // Assuming a 7-bit opcode for instruction decoding
    logic [31:0] instruction; // Assuming a 32-bit instruction width
    logic [31:0] reg_out1;
    logic [31:0] reg_out2;
    logic [31:0] alu_in2;
    logic [3:0] alu_ctrl;
    logic [31:0] alu_result;

    logic Branch,MemRead,MemtoReg,MemWrite,ALUSrc,RegWrite;
    logic [1:0] ALUOp;

    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rs1, rs2, rd;

logic        zero;
logic [31:0] mem_read_data;
logic [31:0] write_data;

    assign opcode = instruction[6:0];
    assign rd = instruction[11:7];
    assign funct3 = instruction[14:12];
    assign rs1 = instruction[19:15];
    assign rs2 = instruction[24:20];
    assign funct7 = instruction[31:25];
// PC u_pc(
//     .clk(clk),
//     .rst(rst),
//     .pc_out(pc_out),
//     .pc_in(pc_in)
//     );

logic [31:0] pc_in_normal;
logic [31:0] pc_in_branch;
Add Add1(
    .in1(pc_out),
    .in2(32'd4),
    .sum(pc_in_normal)
    );
    logic [31:0] imm_shifted;
    assign imm_shifted = imm_out << 1; // Shift left by 1 to get the byte offset
//Question ��what if the highest one is 1?

Add Add2(
    .in1(pc_out),
    .in2(imm_shifted),
    .sum(pc_in_branch)
    );

    assign pc_in = (Branch & zero) ? pc_in_branch : pc_in_normal;


InstructionMem u_instruction_memory(
    .address(pc_out),
    .instruction(instruction)
    );


ImmGen u_imm_gen(
    .instruction(instruction),
    .imm_out(imm_out)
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
);
    assign alu_in2 = ALUSrc ? imm_out : reg_out2;
   ALUControl u_alu_control(
        .ALUOp    (ALUOp),
        .funct3   (funct3),
        .funct7_5 (funct7[5]),
        .alu_ctrl (alu_ctrl)
    );

    ALU u_alu(
        .in1      (reg_out1),
        .in2      (alu_in2),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        .zero     (zero)
    );

ControlUnit u_control(
    .opcode(opcode),
    .Branch(Branch),
    .MemRead(MemRead),
    .MemtoReg(MemtoReg),
    .ALUOp(ALUOp),
    .MemWrite(MemWrite),
    .ALUSrc(ALUSrc),
    .RegWrite(RegWrite)
);

    DataMem u_data_memory(
        .clk        (clk),
        .MemRead    (MemRead),
        .MemWrite   (MemWrite),
        .address    (alu_result),
        .write_data (reg_out2),
        .read_data  (mem_read_data)
    );

    assign write_data = MemtoReg ? mem_read_data : alu_result;

endmodule