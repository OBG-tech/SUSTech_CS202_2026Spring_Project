`timescale 1ns / 1ps

module IFetch(
    input         clk,
    input         rst_n,
    input         branch,
    input         zero,

    input  [31:0] imm,
    output [31:0] inst,

    // Debug signals
    input         cpu_halt,       // 1 = Pause CPU
    input         inst_dbg_en,    // 1 = Use debug address
    input         inst_wr_en,     // 1 = Write enable
    input  [31:0] inst_dbg_addr,  // byte address
    input  [31:0] inst_wr_data,   // Data to write
    output [31:0] inst_rd_data,   // Data read from IMem

    // Debug PC output, optional but recommended
    output [31:0] dbg_pc
);

    reg [31:0] pc;

    // // imem usually uses active-low reset
    // wire rst_n;
    // assign rst_n = ~rst;

    assign dbg_pc = pc;

    // ------------------------------------------------------------
    // Synchronize debug signals to CPU / IMem clock domain
    // ------------------------------------------------------------
    // DebugController may run at 100MHz, while CPU/BRAM may run at 25MHz.
    // So debug signals should be synchronized before accessing IMem.
    // ------------------------------------------------------------

    reg        inst_dbg_en_sync;
    reg        inst_wr_en_sync;
    reg [31:0] inst_dbg_addr_sync;
    reg [31:0] inst_wr_data_sync;

    always @(posedge clk or posedge rst_n) begin
        if (rst_n) begin
            inst_dbg_en_sync   <= 1'b0;
            inst_wr_en_sync    <= 1'b0;
            inst_dbg_addr_sync <= 32'b0;
            inst_wr_data_sync  <= 32'b0;
        end else begin
            inst_dbg_en_sync   <= inst_dbg_en;
            inst_wr_en_sync    <= inst_wr_en;
            inst_dbg_addr_sync <= inst_dbg_addr;
            inst_wr_data_sync  <= inst_wr_data;
        end
    end

    // ------------------------------------------------------------
    // IMem instantiation
    // Do not change module name: imem
    // ------------------------------------------------------------

    imem uimem (
        .clk            (clk),
        .rst_n          (rst_n),

        // CPU normal fetch
        .pc_addr        (pc),
        .inst           (inst),

        // Debug access
        .inst_dbg_en    (inst_dbg_en_sync),
        .inst_wr_en     (inst_wr_en_sync),
        .inst_dbg_addr  (inst_dbg_addr_sync),
        .inst_wr_data   (inst_wr_data_sync),
        .inst_rd_data   (inst_rd_data)
    );

    // ------------------------------------------------------------
    // PC update logic
    // ------------------------------------------------------------
    // cpu_halt = 1: pause PC update
    // branch && zero: branch target
    // otherwise: PC + 4
    // ------------------------------------------------------------

    always @(posedge clk or posedge rst_n) begin
        if (rst_n) begin
            pc <= 32'h0000_0000;
        end else if (cpu_halt) begin
            pc <= pc;
        end else if (branch && zero) begin
            pc <= pc + (imm << 1);
        end else begin
            pc <= pc + 32'd4;
        end
    end

endmodule