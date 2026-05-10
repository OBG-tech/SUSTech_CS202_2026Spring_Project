`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/10 21:12:33
// Design Name: 
// Module Name: IFetch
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


module IFetch(
input clk, rst, branch, zero, rx, write_flag,
input [31:0] imm,
output [31:0] inst,
output reg load_done
    );

    reg [31:0] pc;
    reg rst_n;
    reg [31:0] load_word_count;

    imem uimem ( 
    .clka(clk),
    .rst_n(rst_n),
    .write_flag(write_flag),
    .rx(rx),
    .load_done(load_done),
    .load_word_count(load_word_count),
    .addra(pc[15:2]),
    .douta(inst)
      );
    
    //todo: use small ALU
    always@(negedge clk, posedge rst) begin
        if(rst)
            pc<= 32'h0;
        else if( branch && zero )
            pc<= pc + (imm << 1);
        else
           pc<= pc + 4;    
    end
endmodule
