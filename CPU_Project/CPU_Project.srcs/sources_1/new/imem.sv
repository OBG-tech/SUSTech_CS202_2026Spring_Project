module imem #(
    parameter DEPTH = 512,
    parameter INIT_FILE = "batch_test.txt"
)(
    input         clk,
    input         rst_n,

    // CPU fetch
    input  [31:0] pc_addr,
    output reg [31:0] inst,

    // Debug access
    input         inst_dbg_en,
    input         inst_wr_en,
    input  [31:0] inst_dbg_addr,
    input  [31:0] inst_wr_data,
    output reg [31:0] inst_rd_data,

    output reg [31:0] dbg_inst
);

    localparam ADDR_WIDTH = $clog2(DEPTH);

    (* ram_style = "block" *) reg [31:0] mem [0:DEPTH-1];

    wire [ADDR_WIDTH-1:0] cpu_word_addr = pc_addr[ADDR_WIDTH+1:2];
    wire [ADDR_WIDTH-1:0] dbg_word_addr = inst_dbg_addr[ADDR_WIDTH+1:2];

    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end

    // Port A: CPU instruction fetch. Do not reset mem itself, or Vivado will
    // implement the memory with registers instead of block RAM.
    always @(posedge clk) begin
        if (!rst_n) begin
            inst <= 32'h0000_0000;
        end else begin
            inst <= mem[cpu_word_addr];
        end
    end

    // Port B: UART/debug read-write access.
    always @(posedge clk) begin
        if (!rst_n) begin
            inst_rd_data <= 32'h0000_0000;
            dbg_inst     <= 32'h0000_0000;
        end else if (inst_dbg_en) begin
            if (inst_wr_en) begin
                mem[dbg_word_addr] <= inst_wr_data;
                inst_rd_data       <= inst_wr_data;
                dbg_inst           <= inst_wr_data;
            end else begin
                inst_rd_data <= mem[dbg_word_addr];
                dbg_inst     <= mem[dbg_word_addr];
            end
        end
    end

endmodule
