module ALU(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  alu_ctrl,
    output reg [31:0] res,
    output        zero
);

    assign zero = (res == 32'b0);

    always @(*) begin
        case (alu_ctrl)
            4'b0000: res = a & b;                                       // AND
            4'b0001: res = a | b;                                       // OR
            4'b0010: res = a + b;                                       // ADD
            4'b0011: res = a ^ b;                                       // XOR
            4'b0100: res = a << b[4:0];                                 // SLL
            4'b0101: res = a >> b[4:0];                                 // SRL
            4'b0110: res = a - b;                                       // SUB
            4'b0111: res = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0;  // SLT
            4'b1000: res = ($signed(a) >>> b[4:0]);                     // SRA
            4'b1001: res = (a < b) ? 32'b1 : 32'b0;                    // SLTU
            default: res = 32'b0;
        endcase
    end
endmodule