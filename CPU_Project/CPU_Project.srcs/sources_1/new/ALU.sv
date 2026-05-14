module ALU(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  alu_ctrl,
    output reg [31:0] result,
    output        zero
);

    assign zero = (result == 32'b0);

    always @(*) begin
        case (alu_ctrl)
<<<<<<< HEAD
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
=======
            4'b0000: result = a & b;           // AND
            4'b0001: result = a | b;           // OR
            4'b0010: result = a + b;           // ADD
            4'b0011: result = a ^ b;           // XOR
            4'b0100: result = a << b[4:0];     // SLL
            4'b0101: result = a >> b[4:0];     // SRL
            4'b0110: result = a - b;           // SUB
            4'b0111: result = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0; // SLT
            4'b1000: result = ($signed(a) >>> b[4:0]); // SRA
            default: result = 32'b0;
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
        endcase
    end
endmodule