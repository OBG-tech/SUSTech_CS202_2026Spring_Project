// Sequential signed divider for RISC-V DIV semantics
// Usage: assert `start` for one cycle with inputs `a` and `b` valid.
// `busy` is asserted while computing; `done` pulses high for one cycle when result is ready.
module seq_divider #(
    parameter WIDTH = 32
) (
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 start,
    input  wire [WIDTH-1:0]     a,
    input  wire [WIDTH-1:0]     b,
    output reg  [WIDTH-1:0]     quotient,
    output reg                  done,
    output reg                  busy
);

    localparam IDLE = 1'b0;
    localparam CALC = 1'b1;
    reg state;

    wire             next_sign = a[WIDTH-1] ^ b[WIDTH-1];
    wire [WIDTH-1:0] abs_a     = a[WIDTH-1] ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] abs_b     = b[WIDTH-1] ? (~b + 1'b1) : b;

    wire             is_div_by_zero     = (b == {WIDTH{1'b0}});
    wire             is_special_overflow = (a == {1'b1, {WIDTH-1{1'b0}}} && b == {WIDTH{1'b1}});

    reg [WIDTH-1:0]  comb_quir_reg;
    reg [WIDTH-1:0]  comb_rem_reg;
    reg [2*WIDTH-1:0] temp_a;
    integer i;

    // ------------------------------------------------------------
    // 核心：纯移位和减法的组合逻辑阵列
    // 综合工具会把这个 for 循环直接展平为单周期的硬件除法网格
    // ------------------------------------------------------------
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

    wire [WIDTH-1:0] normal_signed_quotient = next_sign ? (~comb_quir_reg + 1'b1) : comb_quir_reg;

    wire [WIDTH-1:0] final_quotient = is_div_by_zero      ? {WIDTH{1'b1}} :           // 除以0返回 -1
                                      is_special_overflow ? {1'b1, {WIDTH-1{1'b0}}} : // 溢出返回最小负数
                                      normal_signed_quotient;                         // 正常商

    // ------------------------------------------------------------
    // 状态机控制：保持原本的单周期时序和 busy/done 握手信号
    // ------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            quotient <= {WIDTH{1'b0}};
            done     <= 1'b0;
            busy     <= 1'b0;
            state    <= IDLE;
        end else begin
            done <= 1'b0; 

            case (state)
                IDLE: begin
                    if (start) begin
                        busy  <= 1'b1;
                        state <= CALC;
                    end
                end

                CALC: begin
                    quotient <= final_quotient;
                    busy     <= 1'b0;
                    done     <= 1'b1;
                    state    <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule