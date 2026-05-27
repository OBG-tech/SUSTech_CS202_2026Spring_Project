module DataMem #(
    parameter DEPTH = 1024   // Number of 32-bit words (default 1024 = 4KB)
)(
    input wire clk,
    input wire rst_n,

    // CPU interface
    input wire        MemWrite,
    input wire [31:0] addr,
    input wire [31:0] writeData,
    input wire [2:0]  load_funct3,
    output wire [31:0] readData,

    // Debug interface
    input wire        dmem_dbg_en,
    input wire        dmem_wr_en,
    input wire [31:0] dmem_dbg_addr,
    input wire [31:0] dmem_wr_data,
    output wire [31:0] dmem_rd_data
);

    localparam ADDR_WIDTH = $clog2(DEPTH);

    reg [31:0] mem [0:DEPTH-1];

    // Write logic (synchronous)
    always @(posedge clk) begin
        if (dmem_dbg_en) begin
            // Debug write
            if (dmem_wr_en)
                mem[dmem_dbg_addr[ADDR_WIDTH+1:2]] <= dmem_wr_data;
        end else begin
            // CPU write
            if (MemWrite)
                mem[addr[ADDR_WIDTH+1:2]] <= writeData;
        end
    end

    // CPU read: combinational (async) for single-cycle
    wire [31:0] word_data = mem[addr[ADDR_WIDTH+1:2]];
    wire [7:0]  byte_data = (addr[1:0] == 2'b00) ? word_data[7:0]   :
                            (addr[1:0] == 2'b01) ? word_data[15:8]  :
                            (addr[1:0] == 2'b10) ? word_data[23:16] :
                                                   word_data[31:24];
    wire [15:0] half_data = addr[1] ? word_data[31:16] : word_data[15:0];

    reg [31:0] load_data;
    always @(*) begin
        case (load_funct3)
            3'b000:  load_data = {{24{byte_data[7]}}, byte_data};   // LB
            3'b001:  load_data = {{16{half_data[15]}}, half_data};  // LH
            3'b010:  load_data = word_data;                         // LW
            3'b100:  load_data = {24'b0, byte_data};                // LBU
            3'b101:  load_data = {16'b0, half_data};                // LHU
            default: load_data = word_data;
        endcase
    end

    assign readData = load_data;

    // Debug read: combinational
    assign dmem_rd_data = mem[dmem_dbg_addr[ADDR_WIDTH+1:2]];

endmodule