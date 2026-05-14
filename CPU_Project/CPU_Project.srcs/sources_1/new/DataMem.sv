module DataMem(
    input wire clk,
    input wire rst_n,

    // CPU interface
    input wire        MemWrite,
    input wire [31:0] addr,
    input wire [31:0] writeData,
    output wire [31:0] readData,

    // Debug interface
    input wire        dmem_dbg_en,
    input wire        dmem_wr_en,
    input wire [31:0] dmem_dbg_addr,
    input wire [31:0] dmem_wr_data,
    output wire [31:0] dmem_rd_data
);

    // 1024 words = 4KB data memory
    reg [31:0] mem [0:1023];

    // Write logic (synchronous)
    always @(posedge clk) begin
        if (dmem_dbg_en) begin
            // Debug write
            if (dmem_wr_en)
                mem[dmem_dbg_addr[11:2]] <= dmem_wr_data;
        end else begin
            // CPU write
            if (MemWrite)
                mem[addr[11:2]] <= writeData;
        end
    end

    // CPU read: combinational (async) for single-cycle
    assign readData = mem[addr[11:2]];

    // Debug read: combinational
    assign dmem_rd_data = mem[dmem_dbg_addr[11:2]];

endmodule