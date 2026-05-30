// module ALU(
//     input  [31:0] a,
//     input  [31:0] b,
//     input  [3:0]  alu_ctrl,
//     output reg [31:0] result,
//     output        zero
// );

//     assign zero = (result == 32'b0);

//     integer i;
//     reg [63:0] mul_temp;
//     reg [31:0] quot_temp;
//     reg [31:0] rem_temp;

//     always @(*) begin
//         mul_temp = 64'b0;
//         quot_temp = 32'b0;
//         rem_temp = 32'b0;

//         case (alu_ctrl)
//             4'b0000: result = a & b;           // AND
//             4'b0001: result = a | b;           // OR
//             4'b0010: result = a + b;           // ADD
//             4'b0011: result = a ^ b;           // XOR
//             4'b0100: result = a << b[4:0];     // SLL
//             4'b0101: result = a >> b[4:0];     // SRL
//             4'b0110: result = a - b;           // SUB
//             4'b0111: result = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0; // SLT
//             4'b1000: result = ($signed(a) >>> b[4:0]); // SRA
//             4'b1001: result = (a < b) ? 32'b1 : 32'b0; // SLTU
//             4'b1010: begin // MUL
//                 for (i = 0; i < 32; i = i + 1) begin
//                     if (b[i]) begin
//                         mul_temp = mul_temp + ({32'b0, a} << i);
//                     end
//                 end
//                 result = mul_temp[31:0];
//             end
//             4'b1011: begin // DIV
//                 if (b == 32'b0) begin
//                     result = 32'hFFFFFFFF;
//                 end else begin
//                     for (i = 31; i >= 0; i = i - 1) begin
//                         rem_temp = (rem_temp << 1);
//                         rem_temp[0] = a[i];
//                         if (rem_temp >= b) begin
//                             rem_temp = rem_temp - b;
//                             quot_temp[i] = 1'b1;
//                         end
//                     end
//                     result = quot_temp;
//                 end
//             end
//             default: result = 32'b0;
//         endcase
//     end
// endmodule

module ALU(
    input  wire         clk,
    input  wire         rst_n,
    input  wire [31:0]  a,
    input  wire [31:0]  b,
    input  wire [3:0]   alu_ctrl,
    input  wire         start_long_op,
    output wire [31:0]  result,       // 修改为 wire，组合逻辑无缝输出
    output wire         zero,
    output wire         busy
);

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

    // 1. 先声明子模块的连线（解决未声明先使用的编译错误）
    wire        mul_done;
    wire [63:0] mul_result;
    wire        div_done;
    wire [31:0] div_result;

    reg         start_mul;
    reg         start_div;
    reg         op_in_progress;
    reg [3:0]   op_saved;
    reg [31:0]  op_a;
    reg [31:0]  op_b;
    reg [31:0]  long_op_result;       // 专门用来锁存乘除法结果的寄存器

    // 2. 基础算术/逻辑运算（纯组合逻辑直通，0延迟，完美配合流水线）
    wire signed [31:0] signed_a = a;
    wire signed [31:0] signed_b = b;
    wire [31:0] sra_result = signed_a >>> b[4:0];
    wire [31:0] comb_result;
    assign comb_result = (alu_ctrl == CTRL_AND)  ? (a & b) :
                         (alu_ctrl == CTRL_OR)   ? (a | b) :
                         (alu_ctrl == CTRL_ADD)  ? (a + b) :
                         (alu_ctrl == CTRL_XOR)  ? (a ^ b) :
                         (alu_ctrl == CTRL_SLL)  ? (a << b[4:0]) :
                         (alu_ctrl == CTRL_SRL)  ? (a >> b[4:0]) :
                         (alu_ctrl == CTRL_SUB)  ? (a - b) :
                         (alu_ctrl == CTRL_SLT)  ? ((signed_a < signed_b) ? 32'b1 : 32'b0) :
                         (alu_ctrl == CTRL_SRA)  ? sra_result :
                         (alu_ctrl == CTRL_SLTU) ? ((a < b) ? 32'b1 : 32'b0) :
                         32'b0;

    // 3. 长周期乘除法状态机控制
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            op_in_progress  <= 1'b0;
            op_saved        <= 4'b0;
            op_a            <= 32'b0;
            op_b            <= 32'b0;
            start_mul       <= 1'b0;
            start_div       <= 1'b0;
            long_op_result  <= 32'b0;
        end else begin
            // 默认情况下让启动脉冲只维持一个周期，防止死循环
            start_mul <= 1'b0;
            start_div <= 1'b0;

            if (!op_in_progress) begin
                if (start_long_op) begin
                    op_in_progress <= 1'b1;
                    op_a <= a;
                    op_b <= b;
                    if (alu_ctrl == CTRL_MUL) begin
                        start_mul <= 1'b1;
                        op_saved  <= CTRL_MUL;
                    end else if (alu_ctrl == CTRL_DIV) begin
                        start_div <= 1'b1;
                        op_saved  <= CTRL_DIV;
                    end
                end
            end else begin
                // 正在运算中，等待完成信号
                if (op_saved == CTRL_MUL && mul_done) begin
                    long_op_result <= mul_result[31:0];
                    op_in_progress <= 1'b0;
                end else if (op_saved == CTRL_DIV && div_done) begin
                    long_op_result <= div_result;
                    op_in_progress <= 1'b0;
                end
            end
        end
    end


    // Result MUX: for MUL/DIV ops, use the latched long_op_result;
    // for all other ops, use the combinational result.
    assign result = (alu_ctrl == CTRL_MUL || alu_ctrl == CTRL_DIV) ? long_op_result : comb_result;

    assign zero   = (result == 32'b0);
    assign busy   = op_in_progress;

    // 5. 实例化底层硬件
    seq_multiplier u_seq_multiplier(
        .clk    (clk),
        .rst_n  (rst_n),
        .start  (start_mul),
        .a      (op_a),
        .b      (op_b),
        .result (mul_result),
        .done   (mul_done),
        .busy   ()
    );

    seq_divider u_seq_divider(
        .clk      (clk),
        .rst_n    (rst_n),
        .start    (start_div),
        .a        (op_a),
        .b        (op_b),
        .quotient (div_result),
        .done     (div_done),
        .busy     ()
    );

endmodule