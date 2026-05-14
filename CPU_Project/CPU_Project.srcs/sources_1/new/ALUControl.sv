module ALUControl(
    input [1:0] alu_op,
    input [2:0] funct3,
    input       funct7_5,    // Only Instruction[30]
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

    always @(*) begin
        case(alu_op)
            // Load / Store
            // Using addition to calculate effective address: base + offset
            2'b00: alu_ctrl = CTRL_ADD;

            // Branch (beq, bne)
            // Using subtraction to compare: if (a - b) == 0 then beq, else bne
            2'b01: alu_ctrl = CTRL_SUB;

            // R-Type (add, sub, and, or)
            // need funct3 and funct7 to determine the exact operation
            2'b10: begin
                case (funct3)
                    3'b000: begin
                        // add and sub
                        // for the 30th bit of the instruction: add is 0, sub is 1
                        if (funct7_5)
                            alu_ctrl = CTRL_SUB;
                        else
                            alu_ctrl = CTRL_ADD;
                    end
                    3'b111: alu_ctrl = CTRL_AND; // and
                    3'b110: alu_ctrl = CTRL_OR;  // or
                    3'b100: alu_ctrl = CTRL_XOR; // xor
                    3'b001: alu_ctrl = CTRL_SLL; // sll
                    3'b101: begin
                        // srl and sra
                        // for the 30th bit of the instruction: srl is 0, sra is 1
                        if (funct7_5)
                            alu_ctrl = CTRL_SRA;
                        else
                            alu_ctrl = CTRL_SRL;
                    end
                    3'b010: alu_ctrl = CTRL_SLT; // slt
                    default: alu_ctrl = CTRL_ADD;
                endcase
            end

            // I-Type (addi, andi)
            2'b11: begin
                case (funct3)
                    3'b000: alu_ctrl = CTRL_ADD; // addi
                    3'b111: alu_ctrl = CTRL_AND; // andi
                    3'b110: alu_ctrl = CTRL_OR;  // ori
                    3'b010: alu_ctrl = CTRL_SLT; // slti
                    default: alu_ctrl = CTRL_ADD;
                endcase
            end

            default: alu_ctrl = CTRL_ADD;
        endcase
    end

endmodule