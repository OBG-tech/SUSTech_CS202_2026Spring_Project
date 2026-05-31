<<<<<<< HEAD
// Sequential signed divider for RISC-V DIV semantics
// Usage: assert `start` for one cycle with inputs `a` and `b` valid.
// `busy` is asserted while computing; `done` pulses high for one cycle when result is ready.
=======
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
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
<<<<<<< HEAD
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
=======
    localparam COUNT_WIDTH = $clog2(WIDTH + 1);

    reg state;
    reg result_sign;
    reg [COUNT_WIDTH-1:0] count;
    reg [WIDTH-1:0] dividend;
    reg [WIDTH-1:0] divisor;
    reg [WIDTH-1:0] quotient_work;
    reg [WIDTH:0] remainder;

    wire is_div_by_zero = (b == {WIDTH{1'b0}});
    wire is_special_overflow = (a == {1'b1, {WIDTH-1{1'b0}}}) && (b == {WIDTH{1'b1}});
    wire [WIDTH-1:0] abs_a = a[WIDTH-1] ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] abs_b = b[WIDTH-1] ? (~b + 1'b1) : b;
    wire [WIDTH:0] shifted_remainder = {remainder[WIDTH-1:0], dividend[WIDTH-1]};
    wire [WIDTH:0] divisor_ext = {1'b0, divisor};
    wire subtract_en = shifted_remainder >= divisor_ext;
    wire [WIDTH:0] next_remainder = subtract_en ? (shifted_remainder - divisor_ext) : shifted_remainder;
    wire [WIDTH-1:0] next_quotient = {quotient_work[WIDTH-2:0], subtract_en};
    wire [WIDTH-1:0] signed_quotient = result_sign ? (~next_quotient + 1'b1) : next_quotient;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            quotient <= {WIDTH{1'b0}};
            done <= 1'b0;
            busy <= 1'b0;
            result_sign <= 1'b0;
            count <= {COUNT_WIDTH{1'b0}};
            dividend <= {WIDTH{1'b0}};
            divisor <= {WIDTH{1'b0}};
            quotient_work <= {WIDTH{1'b0}};
            remainder <= {(WIDTH+1){1'b0}};
        end else begin
            done <= 1'b0;

            case (state)
                IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        if (is_div_by_zero) begin
                            quotient <= {WIDTH{1'b1}};
                            done <= 1'b1;
                        end else if (is_special_overflow) begin
                            quotient <= {1'b1, {WIDTH-1{1'b0}}};
                            done <= 1'b1;
                        end else begin
                            state <= CALC;
                            busy <= 1'b1;
                            result_sign <= a[WIDTH-1] ^ b[WIDTH-1];
                            count <= {COUNT_WIDTH{1'b0}};
                            dividend <= abs_a;
                            divisor <= abs_b;
                            quotient_work <= {WIDTH{1'b0}};
                            remainder <= {(WIDTH+1){1'b0}};
                        end
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
                    end
                end

                CALC: begin
<<<<<<< HEAD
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
=======
                    if (count == WIDTH - 1) begin
                        quotient <= signed_quotient;
                        done <= 1'b1;
                        busy <= 1'b0;
                        state <= IDLE;
                    end else begin
                        remainder <= next_remainder;
                        quotient_work <= next_quotient;
                        dividend <= {dividend[WIDTH-2:0], 1'b0};
                        count <= count + 1'b1;
                    end
                end

                default: begin
                    state <= IDLE;
                    busy <= 1'b0;
                end
            endcase
        end
    end
endmodule
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
