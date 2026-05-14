module Register(
    input         clk,
    input         rst_n,
    input         RegWrite,
    input  [4:0]  rs1,
    input  [4:0]  rs2,
    input  [4:0]  rd,
    input  [31:0] write_data,
    output [31:0] reg_out1,
    output [31:0] reg_out2,

    // Debug read port
    input  [4:0]  dbg_reg_addr,
    output [31:0] dbg_reg_data
);

    reg [31:0] registers [0:31];

    // Async read (x0 is hardwired to 0)
    assign reg_out1 = (rs1 == 5'b0) ? 32'b0 : registers[rs1];
    assign reg_out2 = (rs2 == 5'b0) ? 32'b0 : registers[rs2];
    assign dbg_reg_data = (dbg_reg_addr == 5'b0) ? 32'b0 : registers[dbg_reg_addr];

    // Sync write
    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'b0;
        end else if (RegWrite && rd != 5'b0) begin
            registers[rd] <= write_data;
        end
    end

endmodule
