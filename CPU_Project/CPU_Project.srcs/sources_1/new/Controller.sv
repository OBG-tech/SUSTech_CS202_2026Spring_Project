`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/09 14:45:29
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

always @(*) begin

case (inst[6:0]) 
7'b0110011: begin // R-type
    regWrite = 1;
    ALUOp = 2'b10;
    branch = 0;
    aluSrc = 0;
    memRead = 0;
    memWrite = 0;
    memToReg = 0;
   end
7'b0010011: begin // I-type
    regWrite = 1;
    ALUOp = 2'b10;
    branch = 0;
    aluSrc = 1;
    memRead = 0;
    memWrite = 0;
    memToReg = 0;
   end
7'b0000011: begin // Load
    regWrite = 1;
    ALUOp = 2'b00;
    branch = 0;
    aluSrc = 1;
    memRead = 1;
    memWrite = 0;
    memToReg = 1;
   end
7'b0100011: begin // Store
    regWrite = 0;
    ALUOp = 2'b00;
    branch = 0;
    aluSrc = 1;
    memRead = 0;
    memWrite = 1;
    memToReg = 0; // Don't care
   end
   7'b1100011: begin // Branch
    regWrite = 0;
    ALUOp = 2'b01;
    branch = 1;
    aluSrc = 0;
    memRead = 0;
    memWrite = 0;
    memToReg = 0; // Don't care
   end
	default: begin
	    regWrite = 0;
	    ALUOp = 2'b00;
	    branch = 0;
	    aluSrc = 0;
	    memRead = 0;
	    memWrite = 0;
	    memToReg = 0;
	   end

endcase

end

endmodule

