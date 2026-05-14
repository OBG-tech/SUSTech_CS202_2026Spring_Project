module ALUControl(
    input [1:0] alu_op,
    input [2:0] funct3,
<<<<<<< HEAD
    input       funct7_5,   // Instruction[30]
    input       opcode_5,   // Instruction[5]: 1=R-type, 0=I-type
=======
    input       funct7_5,    // Only Instruction[30]
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
    output reg [3:0] alu_ctrl
);
    localparam CTRL_AND  = 4'b0000;
    localparam CTRL_OR   = 4'b0001;
    localparam CTRL_ADD  = 4'b0010;
    localparam CTRL_XOR  = 4'b0011;
    localparam CTRL_SLL  = 4'b0100;
    localparam CTRL_SRL  = 4'b0101;
    localparam CTRL_SUB  = 4'b0110;
    localparam CTRL_SLT  = 4'b0111;
    localparam CTRL_SRA  = 4'b1000;
    localparam CTRL_SLTU = 4'b1001;

    always @(*) begin
        case(alu_op)
            // Load / Store / JALR / AUIPC -> ADD
            2'b00: alu_ctrl = CTRL_ADD;

            // Branch -> SUB (for zero flag, though branch logic is separate)
            2'b01: alu_ctrl = CTRL_SUB;

            // R-Type and I-Type ALU
            2'b10: begin
                case (funct3)
                    3'b000: begin
<<<<<<< HEAD
                        // R-type: ADD(funct7_5=0) / SUB(funct7_5=1)
                        // I-type (ADDI): always ADD (ignore funct7_5)
                        if (opcode_5 && funct7_5)
=======
                        // add and sub
                        // for the 30th bit of the instruction: add is 0, sub is 1
                        if (funct7_5)
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
                            alu_ctrl = CTRL_SUB;
                        else
                            alu_ctrl = CTRL_ADD;
                    end
                    3'b001: alu_ctrl = CTRL_SLL;  // SLL / SLLI
                    3'b010: alu_ctrl = CTRL_SLT;  // SLT / SLTI
                    3'b011: alu_ctrl = CTRL_SLTU; // SLTU / SLTIU
                    3'b100: alu_ctrl = CTRL_XOR;  // XOR / XORI
                    3'b101: begin
<<<<<<< HEAD
                        // SRL/SRLI (funct7_5=0) / SRA/SRAI (funct7_5=1)
=======
                        // srl and sra
                        // for the 30th bit of the instruction: srl is 0, sra is 1
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
                        if (funct7_5)
                            alu_ctrl = CTRL_SRA;
                        else
                            alu_ctrl = CTRL_SRL;
                    end
                    3'b110: alu_ctrl = CTRL_OR;   // OR / ORI
                    3'b111: alu_ctrl = CTRL_AND;  // AND / ANDI
                    default: alu_ctrl = CTRL_ADD;
                endcase
            end

            default: alu_ctrl = CTRL_ADD;
        endcase
    end

endmodule