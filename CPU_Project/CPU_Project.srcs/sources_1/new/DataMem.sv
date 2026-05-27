module DataMem #(
    parameter DEPTH = 512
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

    // ========== 单端口 RAM + Mux ==========
    (* ram_style = "block" *) reg [31:0] mem [0:DEPTH-1];

    // Mux: debug mode 选 debug 端口，否则选 CPU 端口
    wire [ADDR_WIDTH-1:0] ram_addr;
    wire [31:0]           ram_din;
    wire                  ram_we;

    wire [ADDR_WIDTH-1:0] cpu_addr = addr[ADDR_WIDTH+1:2];
    wire [ADDR_WIDTH-1:0] dbg_addr = dmem_dbg_addr[ADDR_WIDTH+1:2];

    assign ram_addr = dmem_dbg_en ? dbg_addr      : cpu_addr;
    assign ram_din  = dmem_dbg_en ? dmem_wr_data  : writeData;
    assign ram_we   = dmem_dbg_en ? dmem_wr_en    : MemWrite;

    // ========== 标准单端口 BRAM 模板（write-first）==========
    reg [31:0] ram_dout;

    always @(posedge clk) begin
        if (ram_we) begin
            mem[ram_addr] <= ram_din;
            ram_dout <= ram_din;       // write-first
        end else begin
            ram_dout <= mem[ram_addr]; // read
        end
    end

    // ========== Register funct3 and addr lower bits ==========
    reg [2:0] cpu_funct3_r;
    reg [1:0] cpu_addr_low_r;

    always @(posedge clk) begin
        cpu_funct3_r   <= load_funct3;
        cpu_addr_low_r <= addr[1:0];
    end

    // ========== Byte/Half extension ==========
    wire [31:0] word_data = ram_dout;

    wire [7:0]  byte_data = (cpu_addr_low_r == 2'b00) ? word_data[7:0]   :
                            (cpu_addr_low_r == 2'b01) ? word_data[15:8]  :
                            (cpu_addr_low_r == 2'b10) ? word_data[23:16] :
                                                        word_data[31:24];
    wire [15:0] half_data = cpu_addr_low_r[1] ? word_data[31:16] : word_data[15:0];

    reg [31:0] load_data;
    always @(*) begin
        case (cpu_funct3_r)
            3'b000:  load_data = {{24{byte_data[7]}}, byte_data};   // LB
            3'b001:  load_data = {{16{half_data[15]}}, half_data};  // LH
            3'b010:  load_data = word_data;                         // LW
            3'b100:  load_data = {24'b0, byte_data};                // LBU
            3'b101:  load_data = {16'b0, half_data};                // LHU
            default: load_data = word_data;
        endcase
    end

    assign readData     = load_data;
    assign dmem_rd_data = ram_dout;

endmodule