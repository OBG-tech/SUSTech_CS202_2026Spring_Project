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

    // BRAM: Synchronous Dual-Port
    (* ram_style = "block" *) reg [31:0] mem [0:DEPTH-1];

    // --- Port A: CPU Port (Synchronous Read/Write) ---
    wire [ADDR_WIDTH-1:0] cpu_addr = addr[ADDR_WIDTH+1:2];
    reg [31:0] cpu_word_data;   // Register output for CPU read data

    // Register load_funct3 and lower bits of address to ensure byte/half extension uses the address from the previous cycle
    reg [2:0]  cpu_funct3_r;
    reg [1:0]  cpu_addr_low_r;

    always @(posedge clk) begin
        // CPU Write (disabled during debug mode)
        if (MemWrite && !dmem_dbg_en)
            mem[cpu_addr] <= writeData;

        // CPU Read: write-first behavior
        if (MemWrite && !dmem_dbg_en)
            cpu_word_data <= writeData;
        else
            cpu_word_data <= mem[cpu_addr];

        // Register load_funct3 and address lower bits
        cpu_funct3_r  <= load_funct3;
        cpu_addr_low_r <= addr[1:0];
    end

    // --- Port B: Debug Port (Synchronous Read/Write) ---
    wire [ADDR_WIDTH-1:0] dbg_addr = dmem_dbg_addr[ADDR_WIDTH+1:2];
    reg [31:0] dbg_word_data;   // Register output for debug read data

    always @(posedge clk) begin
        if (dmem_dbg_en) begin
            if (dmem_wr_en) begin
                mem[dbg_addr] <= dmem_wr_data;
                dbg_word_data <= dmem_wr_data;  // write-first: readable immediately after writing
            end else begin
                dbg_word_data <= mem[dbg_addr];
            end
        end
    end

    // --- CPU Read Data: byte/half extension (using registered signals) ---
    wire [31:0] word_data = cpu_word_data;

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

    assign readData = load_data;

    // Debug read output
    assign dmem_rd_data = dbg_word_data;

endmodule