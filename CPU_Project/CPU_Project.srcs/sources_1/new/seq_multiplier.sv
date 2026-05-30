// Fast signed multiplier using ONLY addition and shifting (No '*' operator used).
// It fully flattens into a parallel combinational array under the hood.
module seq_multiplier #(
    parameter WIDTH = 32
) (
    input  wire                 clk,
    input  wire                 rst_n,   
    input  wire                 start,   
    input  wire [WIDTH-1:0]     a,
    input  wire [WIDTH-1:0]     b,
    output reg  [2*WIDTH-1:0]   result,
    output reg                  done,
    output reg                  busy
);

    localparam IDLE = 1'b0;
    localparam CALC = 1'b1;
    reg state;

    wire             next_sign = a[WIDTH-1] ^ b[WIDTH-1];
    wire [WIDTH:0]   abs_a = a[WIDTH-1] ? (~{a[WIDTH-1], a} + 1'b1) : {1'b0, a};
    wire [WIDTH:0]   abs_b = b[WIDTH-1] ? (~{b[WIDTH-1], b} + 1'b1) : {1'b0, b};

    reg [2*WIDTH-1:0] comb_un_result;
    integer i;

    // ------------------------------------------------------------
    // 核心：纯加法与移位的组合逻辑矩阵
    // 综合工具会把这个 for 循环直接展平为单周期的硬件加法阵列
    // ------------------------------------------------------------
    always @(*) begin
        comb_un_result = {2*WIDTH{1'b0}};
        for (i = 0; i < WIDTH; i = i + 1) begin
            if (abs_b[i]) begin
                comb_un_result = comb_un_result + ({ {(WIDTH){1'b0}}, abs_a } << i);
            end
        end
    end

    wire [2*WIDTH-1:0] comb_signed_result = next_sign ? (~comb_un_result + 1'b1) : comb_un_result;

    // ------------------------------------------------------------
    // 状态机控制：保持原本的单周期时序和 busy/done 握手信号
    // ------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            result <= {2*WIDTH{1'b0}};
            done   <= 1'b0;
            busy   <= 1'b0;
            state  <= IDLE;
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
                    result <= comb_signed_result;
                    done   <= 1'b1;
                    state  <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule