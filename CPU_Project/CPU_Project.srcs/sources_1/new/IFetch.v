`timescale 1ns / 1ps

module IFetch(
    input         clk,
    input         rst_n,

    // PC control from execute stage
    input  [1:0]  pc_sel,        // 00=PC+4, 01=PC+imm, 10=JALR target
    input  [31:0] imm,
    input  [31:0] jalr_target,

    // Instruction aligned with pc_out
    output [31:0] inst,
    output [31:0] pc_out,
    output [31:0] pc_plus4,

    // Debug-visible executing PC
    output [31:0] pc_dbg,

    // Debug/control
    input         cpu_halt,
    input         inst_dbg_en,
    input         inst_wr_en,
    input  [31:0] inst_dbg_addr,
    input  [31:0] inst_wr_data,
    output [31:0] inst_rd_data,
    output        dbg_inst_led
);

    localparam PC_NEXT   = 2'b00;
    localparam PC_BRANCH = 2'b01;
    localparam PC_JALR   = 2'b10;
    localparam INST_NOP  = 32'h0000_0013; // addi x0, x0, 0

    reg [31:0] fetch_pc;
    reg [31:0] inst_pc;
    reg        flush;

    wire [31:0] pc_seq    = fetch_pc + 32'd4;
    wire [31:0] pc_branch = inst_pc + imm;
    wire [31:0] pc_jalr   = jalr_target & 32'hFFFF_FFFE;

    reg [31:0] next_fetch_pc;
    wire       redirect = (pc_sel != PC_NEXT);

    always @(*) begin
        case (pc_sel)
            PC_BRANCH: next_fetch_pc = pc_branch;
            PC_JALR:   next_fetch_pc = pc_jalr;
            PC_NEXT:   next_fetch_pc = pc_seq;
            default:   next_fetch_pc = pc_seq;
        endcase
    end

    // imem is synchronous: inst returned after a clock edge belongs to the
    // fetch_pc value presented before that edge.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fetch_pc <= 32'h0000_0000;
            inst_pc  <= 32'h0000_0000;
            flush    <= 1'b0;
        end else if (!inst_dbg_en) begin
            inst_pc <= fetch_pc;

            if (!cpu_halt) begin
                fetch_pc <= next_fetch_pc;
                flush    <= redirect;
            end else begin
                flush    <= 1'b0;
            end
        end
    end

    wire [31:0] imem_inst;
    wire [31:0] dbg_inst;

    imem uimem (
        .clk           (clk),
        .rst_n         (rst_n),
        .pc_addr       (fetch_pc),
        .inst          (imem_inst),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),
        .dbg_inst      (dbg_inst)
    );

    assign inst         = flush ? INST_NOP : imem_inst;
    assign pc_out       = inst_pc;
    assign pc_plus4     = inst_pc + 32'd4;
    assign pc_dbg       = inst_pc;
    assign dbg_inst_led = (dbg_inst != 32'h0000_0000);

endmodule
