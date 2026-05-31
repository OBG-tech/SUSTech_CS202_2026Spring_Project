<<<<<<< HEAD
// Fast signed multiplier using ONLY addition and shifting (No '*' operator used).
// It fully flattens into a parallel combinational array under the hood.
=======
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
module seq_multiplier #(
    parameter WIDTH = 32
) (
    input  wire                 clk,
<<<<<<< HEAD
    input  wire                 rst_n,   
    input  wire                 start,   
=======
    input  wire                 rst_n,
    input  wire                 start,
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
    input  wire [WIDTH-1:0]     a,
    input  wire [WIDTH-1:0]     b,
    output reg  [2*WIDTH-1:0]   result,
    output reg                  done,
    output reg                  busy
);

    localparam IDLE = 1'b0;
    localparam CALC = 1'b1;
<<<<<<< HEAD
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
=======
    localparam COUNT_WIDTH = $clog2(WIDTH + 1);

    reg state;
    reg result_sign;
    reg [COUNT_WIDTH-1:0] count;
    reg [WIDTH-1:0] multiplier;
    reg [2*WIDTH-1:0] multiplicand;
    reg [2*WIDTH-1:0] product;

    wire [WIDTH-1:0] abs_a = a[WIDTH-1] ? (~a + 1'b1) : a;
    wire [WIDTH-1:0] abs_b = b[WIDTH-1] ? (~b + 1'b1) : b;
    wire [2*WIDTH-1:0] addend = multiplier[0] ? multiplicand : {2*WIDTH{1'b0}};
    wire [2*WIDTH-1:0] next_product = product + addend;
    wire [2*WIDTH-1:0] signed_product = result_sign ? (~next_product + 1'b1) : next_product;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            result <= {2*WIDTH{1'b0}};
            done <= 1'b0;
            busy <= 1'b0;
            result_sign <= 1'b0;
            count <= {COUNT_WIDTH{1'b0}};
            multiplier <= {WIDTH{1'b0}};
            multiplicand <= {2*WIDTH{1'b0}};
            product <= {2*WIDTH{1'b0}};
        end else begin
            done <= 1'b0;

            case (state)
                IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        state <= CALC;
                        busy <= 1'b1;
                        result_sign <= a[WIDTH-1] ^ b[WIDTH-1];
                        count <= {COUNT_WIDTH{1'b0}};
                        multiplier <= abs_b;
                        multiplicand <= {{WIDTH{1'b0}}, abs_a};
                        product <= {2*WIDTH{1'b0}};
>>>>>>> 16305ced69da036d61a88579b4f859b9ae721af9
                    end
                end

                CALC: begin
<<<<<<< HEAD
                    result <= comb_signed_result;
                    done   <= 1'b1;
                    state  <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end
endmodule
=======
                    if (count == WIDTH - 1) begin
                        result <= signed_product;
                        done <= 1'b1;
                        busy <= 1'b0;
                        state <= IDLE;
                    end else begin
                        product <= next_product;
                        multiplicand <= multiplicand << 1;
                        multiplier <= multiplier >> 1;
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
