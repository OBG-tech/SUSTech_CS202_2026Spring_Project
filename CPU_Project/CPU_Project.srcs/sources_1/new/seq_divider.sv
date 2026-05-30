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
                    end
                end

                CALC: begin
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
