// Pure combinational signed multiplier using ONLY addition and shifting.
// NO clock, NO reset, NO sequential logic. Single-cycle instantaneous output.
module mul_comb #(
    parameter WIDTH = 32
) (
    input  wire [WIDTH-1:0]     a,
    input  wire [WIDTH-1:0]     b,
    output wire [WIDTH-1:0]     result
);

    // 1. 前置组合逻辑：解析符号位并提取绝对值（用取反加一代替负号）
    wire             next_sign = a[WIDTH-1] ^ b[WIDTH-1];
    wire [WIDTH-1:0] abs_a     = a[WIDTH-1] ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] abs_b     = b[WIDTH-1] ? (~b + 1'b1) : b;

    // 2. 用 always @(*) 模拟纯组合逻辑的移位加法阵列
    reg [2*WIDTH-1:0] comb_prod_reg;
    integer i;

    always @(*) begin
        comb_prod_reg = {(2*WIDTH){1'b0}}; // 必须每次清零，否则会产生锁存器
        
        // 展平的硬件乘法网格
        for (i = 0; i < WIDTH; i = i + 1) begin
            if (abs_b[i]) begin
                comb_prod_reg = comb_prod_reg + ( { {(WIDTH){1'b0}}, abs_a } << i );
            end
        end
    end

    // 3. 最终有符号乘积的转化与截断
    wire [WIDTH-1:0] normal_signed_result = next_sign ? (~comb_prod_reg[WIDTH-1:0] + 1'b1) : comb_prod_reg[WIDTH-1:0];

    // 直接通过 assign 连到输出端口
    assign result = normal_signed_result;

endmodule