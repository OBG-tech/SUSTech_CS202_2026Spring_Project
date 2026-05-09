`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/08 16:39:33
// Design Name: 
// Module Name: Controller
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

module Controller(
input [31:0] inst,
output reg branch, aluSrc, memRead, memWrite, memToReg, 
output reg regWrite,
output reg [1:0] ALUOp
    );


// complete your code here
 
    wire [6:0] opcode = inst[6:0];

    always @(*) begin
        branch   = 0;
        aluSrc   = 0;
        memRead  = 0;
        memWrite = 0;
        memToReg = 0;
        regWrite = 0;
        ALUOp    = 2'b00;

        case(opcode)
            7'b1100011: begin // B-type 
                branch = 1;
                ALUOp  = 2'b01;
            end
            
            7'b0110011: begin // R-type 
                regWrite = 1;
                ALUOp    = 2'b10;
            end
            
            7'b0010011: begin // I-type 
                aluSrc   = 1;
                regWrite = 1;
                ALUOp    = 2'b00;
            end
            
            7'b0000011: begin // I-type-mem
                aluSrc   = 1;
                memRead  = 1;
                memToReg = 1; 
                regWrite = 1;
                ALUOp    = 2'b00;
            end
            
            7'b0100011: begin // S-type 
                aluSrc   = 1;
                memWrite = 1;
                ALUOp    = 2'b00;
            end
            
            default: begin//todo: others type
            end
        endcase
    end 
    
endmodule