// module ALUControl(
//     input [1:0] alu_op,
//     input [2:0] funct3,
//     input       funct7_5,   // Instruction[30]
//     input       opcode_5,   // Instruction[5]: 1=R-type, 0=I-type
//     output reg [3:0] alu_ctrl
// );
//     localparam CTRL_AND  = 4'b0000;
//     localparam CTRL_OR   = 4'b0001;
//     localparam CTRL_ADD  = 4'b0010;
//     localparam CTRL_XOR  = 4'b0011;
//     localparam CTRL_SLL  = 4'b0100;
//     localparam CTRL_SRL  = 4'b0101;
//     localparam CTRL_SUB  = 4'b0110;
//     localparam CTRL_SLT  = 4'b0111;
//     localparam CTRL_SRA  = 4'b1000;
//     localparam CTRL_SLTU = 4'b1001;

//     always @(*) begin
//         case(alu_op)
//             // Load / Store / JALR / AUIPC -> ADD
//             2'b00: alu_ctrl = CTRL_ADD;

//             // Branch -> SUB (for zero flag, though branch logic is separate)
//             2'b01: alu_ctrl = CTRL_SUB;

//             // R-Type and I-Type ALU
//             2'b10: begin
//                 case (funct3)
//                     3'b000: begin
//                         // R-type: ADD(funct7_5=0) / SUB(funct7_5=1)
//                         // I-type (ADDI): always ADD (ignore funct7_5)
//                         if (opcode_5 && funct7_5)
//                             alu_ctrl = CTRL_SUB;
//                         else
//                             alu_ctrl = CTRL_ADD;
//                     end
//                     3'b001: alu_ctrl = CTRL_SLL;  // SLL / SLLI
//                     3'b010: alu_ctrl = CTRL_SLT;  // SLT / SLTI
//                     3'b011: alu_ctrl = CTRL_SLTU; // SLTU / SLTIU
//                     3'b100: alu_ctrl = CTRL_XOR;  // XOR / XORI
//                     3'b101: begin
//                         // SRL/SRLI (funct7_5=0) / SRA/SRAI (funct7_5=1)
//                         if (funct7_5)
//                             alu_ctrl = CTRL_SRA;
//                         else
//                             alu_ctrl = CTRL_SRL;
//                     end
//                     3'b110: alu_ctrl = CTRL_OR;   // OR / ORI
//                     3'b111: alu_ctrl = CTRL_AND;  // AND / ANDI
//                     default: alu_ctrl = CTRL_ADD;
//                 endcase
//             end

//             default: alu_ctrl = CTRL_ADD;
//         endcase
//     end

// endmodule

module ALUControl(
    input [1:0] alu_op,
    input [2:0] funct3,
    input       funct7_5,   // Instruction[30]
    input       opcode_5,   // Instruction[5]: 1=R-type, 0=I-type
    output reg [3:0] alu_ctrl
);
    // 原有的控制码定义
    localparam CTRL_AND  = 4'b0000;
    localparam CTRL_OR   = 4'b0001;
    localparam CTRL_ADD  = 4'b0010;
    localparam CTRL_XOR  = 4'b0011;
    localparam CTRL_SLL  = 4'b0100;
    localparam CTRL_SRL  = 4'b0101;
    localparam CTRL_SUB  = 4'b0110;
    localparam CTRL_SLT  = 4'b0111;
    localparam CTRL_SRA  = 4'b1000;
    localparam CTRL_SLTU = 4'b1001;
    localparam CTRL_MUL  = 4'b1010;
    localparam CTRL_DIV  = 4'b1011;

    // 提取出核心的 funct7[5] 和 M扩展标志位 funct7[0]
    wire funct7_5 = funct7[5];
    wire is_m_ext = (funct7 == 7'b0000001); // M扩展(乘除法)无法单纯靠1个bit分出，最好保留整包或检测最低位
    
    // 新增：M扩展控制码定义（需与你的顶层 ALU 内部匹配）
    localparam CTRL_MUL  = 4'b1010; // 乘法控制码
    localparam CTRL_DIV  = 4'b1011; // 除法控制码

    // 内部快捷别名，方便兼容老代码
    wire funct7_5 = funct7[5]; // 指令第 30 位
    wire funct7_0 = funct7[0]; // 指令第 25 位（RV32M的标准标志）

    always @(*) begin
        case(alu_op)
            // Load / Store / JALR / AUIPC -> ADD
            2'b00: alu_ctrl = CTRL_ADD;

            // Branch -> SUB
            // Branch -> SUB
            2'b01: alu_ctrl = CTRL_SUB;

            // R-Type and I-Type ALU
            2'b10: begin
                // 首先拦截 M 扩展指令：必须是 R-type (opcode_5=1) 且 funct7[0]=1
                if (opcode_5 && funct7_0) begin
                    case (funct3)
                        3'b000:  alu_ctrl = CTRL_MUL; // MUL 指令
                        3'b100:  alu_ctrl = CTRL_DIV; // DIV 指令
                        default: alu_ctrl = CTRL_ADD; // 如果有 MULH/REM 等可后续扩展
                    endcase
                end
                // 如果不是 M 扩展，则进入原本的基础指令标准译码
                else begin
                    case (funct3)
                        3'b000: begin
                            // R-type: ADD(funct7_5=0) / SUB(funct7_5=1)
                            // I-type (ADDI): always ADD
                            if (opcode_5 && funct7_5)
                                alu_ctrl = CTRL_SUB;
                            else
                                alu_ctrl = CTRL_ADD;
                        end
                        3'b001: alu_ctrl = CTRL_SLL;  // SLL / SLLI
                        3'b010: alu_ctrl = CTRL_SLT;  // SLT / SLTI
                        3'b011: alu_ctrl = CTRL_SLTU; // SLTU / SLTIU
                        3'b100: alu_ctrl = CTRL_XOR;  // XOR / XORI
                        3'b101: begin
                            // SRL/SRLI (funct7_5=0) / SRA/SRAI (funct7_5=1)
                            if (funct7_5)
                                alu_ctrl = CTRL_SRA;
                            else
                                alu_ctrl = CTRL_SRL;
                        end
                        3'b110: alu_ctrl = CTRL_OR;   // OR / ORI
                        3'b111: alu_ctrl = CTRL_AND;  // AND / ANDI
                        default: alu_ctrl = CTRL_ADD;
                    endcase
                end
            end

            default: alu_ctrl = CTRL_ADD;
        endcase
    end

endmodule

// module ALUControl(
//     input [1:0] alu_op,
//     input [2:0] funct3,
//     input [6:0] funct7,
//     input      opcode_5,   // Instruction[5]: 1=R-type, 0=I-type
//     output reg [3:0] alu_ctrl
// );
//     localparam CTRL_AND  = 4'b0000;
//     localparam CTRL_OR   = 4'b0001;
//     localparam CTRL_ADD  = 4'b0010;
//     localparam CTRL_XOR  = 4'b0011;
//     localparam CTRL_SLL  = 4'b0100;
//     localparam CTRL_SRL  = 4'b0101;
//     localparam CTRL_SUB  = 4'b0110;
//     localparam CTRL_SLT  = 4'b0111;
//     localparam CTRL_SRA  = 4'b1000;
//     localparam CTRL_SLTU = 4'b1001;
//     localparam CTRL_MUL  = 4'b1010;
//     localparam CTRL_DIV  = 4'b1011;

//     // 提取出核心的 funct7[5] 和 M扩展标志位 funct7[0]
//     wire funct7_5 = funct7[5];
//     wire is_m_ext = (funct7 == 7'b0000001); // M扩展(乘除法)无法单纯靠1个bit分出，最好保留整包或检测最低位

//     always @(*) begin
//         case(alu_op)
//             // Load / Store / JALR / AUIPC -> ADD
//             2'b00: alu_ctrl = CTRL_ADD;

//             // Branch -> SUB
//             2'b01: alu_ctrl = CTRL_SUB;

//             // R-Type and I-Type ALU
//             2'b10: begin
//                 case (funct3)
//                     3'b000: begin
//                         // 优化：只有 R-type (opcode_5=1) 且 funct7_5=1 时才是 SUB
//                         if (opcode_5 && funct7_5)
//                             alu_ctrl = CTRL_SUB;
//                         else if (opcode_5 && is_m_ext)
//                             alu_ctrl = CTRL_MUL;
//                         else
//                             alu_ctrl = CTRL_ADD;
//                     end
                    
//                     3'b001: alu_ctrl = CTRL_SLL;  // SLL / SLLI
//                     3'b010: alu_ctrl = CTRL_SLT;  // SLT / SLTI
//                     3'b011: alu_ctrl = CTRL_SLTU; // SLTU / SLTIU
                    
//                     3'b100: begin
//                         if (opcode_5 && is_m_ext)
//                             alu_ctrl = CTRL_DIV;
//                         else
//                             alu_ctrl = CTRL_XOR;  // XOR / XORI
//                     end
                    
//                     3'b101: begin
//                         // 优化：无论 R-type 还是 I-type (SRAI)，都直接看 funct7_5
//                         if (funct7_5)
//                             alu_ctrl = CTRL_SRA;  // 算术右移
//                         else
//                             alu_ctrl = CTRL_SRL;  // 逻辑右移
//                     end
                    
//                     3'b110: alu_ctrl = CTRL_OR;   // OR / ORI
//                     3'b111: alu_ctrl = CTRL_AND;  // AND / ANDI
//                     default: alu_ctrl = CTRL_ADD;
//                 endcase
//             end

//             default: alu_ctrl = CTRL_ADD;
//         endcase
//     end

// endmodule