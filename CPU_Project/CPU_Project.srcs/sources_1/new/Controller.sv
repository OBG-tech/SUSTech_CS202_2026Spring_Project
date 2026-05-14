`timescale 1ns / 1ps

module Controller(
    input [6:0] opcode,
    output reg       RegWrite,
    output reg       ALUSrc,      // 0=reg, 1=imm for ALU input 2
    output reg       ALUSrc1,     // 0=reg, 1=PC for ALU input 1 (AUIPC)
    output reg       MemWrite,
    output reg       MemRead,
    output reg       Branch,
    output reg       Jump,        // JAL
    output reg       JumpReg,     // JALR
    output reg [1:0] ALUOp,
    output reg [1:0] WBSel        // 00=ALU, 01=Mem, 10=PC+4, 11=Imm(LUI)
);

    always @(*) begin
        // Defaults
        RegWrite = 0; ALUSrc = 0; ALUSrc1 = 0;
        MemWrite = 0; MemRead = 0;
        Branch = 0; Jump = 0; JumpReg = 0;
        ALUOp = 2'b00; WBSel = 2'b00;

        case (opcode)
            7'b0110011: begin // R-type
                RegWrite = 1;
                ALUOp    = 2'b10;
            end

            7'b0010011: begin // I-type ALU (ADDI, ANDI, ORI, etc.)
                RegWrite = 1;
                ALUSrc   = 1;
                ALUOp    = 2'b10;
            end

            7'b0000011: begin // Load (LW) - I-type format
                RegWrite = 1;
                ALUSrc   = 1;
                MemRead  = 1;
                WBSel    = 2'b01;
            end

            7'b0100011: begin // Store (SW)
                ALUSrc   = 1;
                MemWrite = 1;
            end

            7'b1100011: begin // Branch (BEQ, BNE, BLT, BGE)
                Branch   = 1;
                ALUOp    = 2'b01;
            end

            7'b1101111: begin // JAL
                RegWrite = 1;
                Jump     = 1;
                WBSel    = 2'b10; // rd = PC + 4
            end

            7'b1100111: begin // JALR
                RegWrite = 1;
                ALUSrc   = 1;
                JumpReg  = 1;
                WBSel    = 2'b10; // rd = PC + 4
            end

            7'b0110111: begin // LUI
                RegWrite = 1;
                WBSel    = 2'b11; // rd = imm
            end

            7'b0010111: begin // AUIPC
                RegWrite = 1;
                ALUSrc   = 1;
                ALUSrc1  = 1;     // ALU input 1 = PC
                // ALUOp = 00 -> ADD, so result = PC + imm
            end

            default: begin
                // NOP / unknown
            end
        endcase
    end

endmodule
