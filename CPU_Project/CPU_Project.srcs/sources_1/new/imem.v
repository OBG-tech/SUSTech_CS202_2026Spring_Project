module imem #(
    parameter DEPTH = 1024,
    parameter INIT_FILE = "inst.txt"
)(
    input         clk,
    input         rst_n,

    // CPU fetch (async/combinational read)
    input  [31:0] pc_addr,
    output [31:0] inst,

    // Debug access (sync read/write)
    input         inst_dbg_en,
    input         inst_wr_en,
    input  [31:0] inst_dbg_addr,
    input  [31:0] inst_wr_data,
    output reg [31:0] inst_rd_data
);

    reg [31:0] mem [0:DEPTH-1];

    wire [31:0] cpu_word_addr;
    wire [31:0] dbg_word_addr;

    assign cpu_word_addr = pc_addr[31:2];
    assign dbg_word_addr = inst_dbg_addr[31:2];

    initial begin
        if (INIT_FILE != "") begin
           $readmemh(INIT_FILE, mem);
        end
          // I-type
        // mem[0]  = 32'h00A00093;  // addi x1, x0, 10
        // mem[1]  = 32'h01400113;  // addi x2, x0, 20
        // mem[2]  = 32'hFFF00193;  // addi x3, x0, -1
        // mem[3]  = 32'h0FF1F213;  // andi x4, x3, 0xFF
        // mem[4]  = 32'h12306293;  // ori  x5, x0, 0x123
        // mem[5]  = 32'h00F1C313;  // xori x6, x3, 0x0F
        // mem[6]  = 32'h0001A393;  // slti x7, x3, 0
        // mem[7]  = 32'h0140B413;  // sltiu x8, x1, 20
        // mem[8]  = 32'h00209493;  // slli x9, x1, 2
        // mem[9]  = 32'h01C1D513;  // srli x10, x3, 28
        // mem[10] = 32'h41C1D593;  // srai x11, x3, 28
        
        // // R-type
        // mem[11] = 32'h00208633;  // add  x12, x1, x2
        // mem[12] = 32'h401106B3;  // sub  x13, x2, x1
        // mem[13] = 32'h0041F733;  // and  x14, x3, x4
        // mem[14] = 32'h0020E7B3;  // or   x15, x1, x2
        // mem[15] = 32'h0020C833;  // xor  x16, x1, x2
        // mem[16] = 32'h00A098B3;  // sll  x17, x1, x1
        // mem[17] = 32'h0011A933;  // slt  x18, x3, x1
        // mem[18] = 32'h0030B9B3;  // sltu x19, x1, x3
        
        // // U-type
        // mem[19] = 32'h12345A37;  // lui   x20, 0x12345
        // mem[20] = 32'h00000A97;  // auipc x21, 0
        
        // // Store / Load
        // mem[21] = 32'h00102023;  // sw x1, 0(x0)
        // mem[22] = 32'h00202223;  // sw x2, 4(x0)
        // mem[23] = 32'h00002B03;  // lw x22, 0(x0)
        // mem[24] = 32'h00402B83;  // lw x23, 4(x0)
        
        // // Branch
        // mem[25] = 32'h00110463;  // beq x22, x1, +8
        // mem[26] = 32'h06300C13;  // addi x24, x0, 99 (skip)
        // mem[27] = 32'h00100C13;  // addi x24, x0, 1
        // mem[28] = 32'h00209463;  // bne x1, x2, +8
        // mem[29] = 32'h06300C93;  // addi x25, x0, 99 (skip)
        // mem[30] = 32'h00200C93;  // addi x25, x0, 2
        // mem[31] = 32'h0011C463;  // blt x3, x1, +8
        // mem[32] = 32'h06300D13;  // addi x26, x0, 99 (skip)
        // mem[33] = 32'h00300D13;  // addi x26, x0, 3
        // mem[34] = 32'h0010D463;  // bge x2, x1, +8
        // mem[35] = 32'h06300D93;  // addi x27, x0, 99 (skip)
        // mem[36] = 32'h00400D93;  // addi x27, x0, 4
        
        // // JAL
        // mem[37] = 32'h008000EF;  // jal x28, +8
        // mem[38] = 32'h06300E93;  // addi x29, x0, 99 (skip)
        // mem[39] = 32'h00500E93;  // addi x29, x0, 5
        
        // // ����
        // mem[40] = 32'h02A00F93;  // addi x31, x0, 42
        // mem[41] = 32'h0000006F;  // jal x0, 0 (��ѭ��)
    end

    // CPU: combinational (async) read single-cycle friendly
    assign inst = mem[cpu_word_addr];

    // Debug: synchronous read/write
    always @(posedge clk) begin
        if (inst_dbg_en) begin
            if (inst_wr_en) begin
                mem[dbg_word_addr] <= inst_wr_data;
            end
            inst_rd_data <= mem[dbg_word_addr];
        end
    end

endmodule

