// Pure combinational signed divider using ONLY subtraction and shifting.
// NO clock, NO reset, NO sequential logic. Single-cycle instantaneous output.
module div_comb #(
    parameter WIDTH = 32
) (
    input  wire [WIDTH-1:0]     a,
    input  wire [WIDTH-1:0]     b,
    output wire [WIDTH-1:0]     quotient
);

    // 1. 前置组合逻辑：解析符号位并提取绝对值
    wire             next_sign = a[WIDTH-1] ^ b[WIDTH-1];
    wire [WIDTH-1:0] abs_a     = a[WIDTH-1] ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] abs_b     = b[WIDTH-1] ? (~b + 1'b1) : b;

    // 2. RISC-V 特殊边界拦截
    wire             is_div_by_zero      = (b == {WIDTH{1'b0}});
    wire             is_special_overflow = (a == {1'b1, {WIDTH-1{1'b0}}} && b == {WIDTH{1'b1}});

    // 3. 纯移位和减法的试商逻辑
    reg [WIDTH-1:0]  comb_quir_reg;
    reg [WIDTH-1:0]  comb_rem_reg;
    reg [2*WIDTH-1:0] temp_a;
    integer i;

    always @(*) begin
        temp_a        = { {(WIDTH){1'b0}}, abs_a };
        comb_quir_reg = {WIDTH{1'b0}};
        comb_rem_reg  = {WIDTH{1'b0}};
        
        for (i = WIDTH-1; i >= 0; i = i - 1) begin
            comb_rem_reg = (comb_rem_reg << 1) | temp_a[i];
            
            if (comb_rem_reg >= abs_b) begin
                comb_rem_reg  = comb_rem_reg - abs_b;
                comb_quir_reg[i] = 1'b1;
            end else begin
                comb_quir_reg[i] = 1'b0; 
            end
        end
    end

    // 4. 符号恢复与最终结果导出
    wire [WIDTH-1:0] normal_signed_quotient = next_sign ? (~comb_quir_reg + 1'b1) : comb_quir_reg;

    assign quotient = is_div_by_zero      ? {WIDTH{1'b1}} : 
                      is_special_overflow ? {1'b1, {WIDTH-1{1'b0}}} : 
                      normal_signed_quotient;

endmodule