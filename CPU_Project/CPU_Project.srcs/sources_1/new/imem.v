module imem #(
    parameter DEPTH = 1024,
    parameter INIT_FILE = "inst.txt"
)(
    input         clk,
    input         rst,

    // CPU fetch
    input  [31:0] pc_addr,
    output reg [31:0] inst,

    // Debug access
    input         inst_dbg_en,
    input         inst_wr_en,
    input  [31:0] inst_dbg_addr,
    input  [31:0] inst_wr_data,
    output reg [31:0] inst_rd_data
);

    // Force synthesis to BRAM
    (* ram_style = "block" *) reg [31:0] mem [0:DEPTH-1];

    wire [31:0] cpu_word_addr;
    wire [31:0] dbg_word_addr;

    assign cpu_word_addr = pc_addr[31:2];
    assign dbg_word_addr = inst_dbg_addr[31:2];

    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    always @(posedge clk) begin
        if (inst_dbg_en) begin
            // Debug mode
            if (inst_wr_en) begin
                mem[dbg_word_addr] <= inst_wr_data;
            end

            inst_rd_data <= mem[dbg_word_addr];
        end else begin
            // CPU normal fetch mode
            inst <= mem[cpu_word_addr];
        end
    end

endmodule