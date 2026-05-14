module ALU(
    input  [31:0] a,
    input  [31:0] b,
    input  [3:0]  alu_ctrl,
    output reg [31:0] result,
    output        zero
);

    assign zero = (result == 32'b0);

    integer i;
    reg [63:0] mul_temp;
    reg [31:0] quot_temp;
    reg [31:0] rem_temp;

    always @(*) begin
        mul_temp = 64'b0;
        quot_temp = 32'b0;
        rem_temp = 32'b0;

        case (alu_ctrl)
            4'b0000: result = a & b;           // AND
            4'b0001: result = a | b;           // OR
            4'b0010: result = a + b;           // ADD
            4'b0011: result = a ^ b;           // XOR
            4'b0100: result = a << b[4:0];     // SLL
            4'b0101: result = a >> b[4:0];     // SRL
            4'b0110: result = a - b;           // SUB
            4'b0111: result = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0; // SLT
            4'b1000: result = ($signed(a) >>> b[4:0]); // SRA
            4'b1001: result = (a < b) ? 32'b1 : 32'b0; // SLTU
            4'b1010: begin // MUL
                for (i = 0; i < 32; i = i + 1) begin
                    if (b[i]) begin
                        mul_temp = mul_temp + ({32'b0, a} << i);
                    end
                end
                result = mul_temp[31:0];
            end
            4'b1011: begin // DIV
                if (b == 32'b0) begin
                    result = 32'hFFFFFFFF;
                end else begin
                    for (i = 31; i >= 0; i = i - 1) begin
                        rem_temp = (rem_temp << 1);
                        rem_temp[0] = a[i];
                        if (rem_temp >= b) begin
                            rem_temp = rem_temp - b;
                            quot_temp[i] = 1'b1;
                        end
                    end
                    result = quot_temp;
                end
            end
            default: result = 32'b0;
        endcase
    end
endmodule