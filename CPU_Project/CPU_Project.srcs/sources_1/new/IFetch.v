`timescale 1ns / 1ps

module IFetch(
    input         clk,
    input         rst_n,       // Active-low reset

    // PC control
    input  [1:0]  pc_sel,      // 00=PC+4, 01=PC+imm (branch/JAL), 10=JALR target
    input  [31:0] imm,
    input  [31:0] jalr_target,

    // Instruction output
    output [31:0] inst,
    output [31:0] pc_out,      // Current PC
    output [31:0] pc_plus4,    // PC + 4 (for JAL/JALR link)

    // Debug signals
    input         cpu_halt,
    input         inst_dbg_en,
    input         inst_wr_en,
    input  [31:0] inst_dbg_addr,
    input  [31:0] inst_wr_data,
    output [31:0] inst_rd_data
);

    reg [31:0] pc;

    assign pc_out   = pc;
    assign pc_plus4 = pc + 32'd4;

    // Next PC calculation
    wire [31:0] next_pc;
    assign next_pc = (pc_sel == 2'b01) ? (pc + imm) :                   // Branch / JAL
                     (pc_sel == 2'b10) ? (jalr_target & 32'hFFFFFFFE) : // JALR (clear LSB)
                     pc_plus4;                                           // Default: PC+4

    // PC register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 32'h0000_0000;
        end else if (!cpu_halt) begin
            pc <= next_pc;
        end
        // When cpu_halt=1, PC holds its value
    end

    // IMem instantiation
    imem uimem (
        .clk            (clk),
        .rst_n          (rst_n),
        .pc_addr        (pc),
        .inst           (inst),
        .inst_dbg_en    (inst_dbg_en),
        .inst_wr_en     (inst_wr_en),
        .inst_dbg_addr  (inst_dbg_addr),
        .inst_wr_data   (inst_wr_data),
        .inst_rd_data   (inst_rd_data)
    );

endmodule