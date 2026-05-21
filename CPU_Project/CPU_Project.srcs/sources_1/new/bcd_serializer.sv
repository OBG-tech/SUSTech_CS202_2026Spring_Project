`timescale 1ns / 1ps

module bcd_serializer(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] value,
    output reg  [7:0]  ascii,
    output reg         valid,
    output reg         busy
);

    localparam S_IDLE       = 3'd0;
    localparam S_DIVIDE     = 3'd1;
    localparam S_PREFIX     = 3'd2;
    localparam S_DIGITS     = 3'd3;
    localparam S_TRAIL_NL   = 3'd4;

    reg [2:0] state;
    reg [31:0] div_value;
    reg [3:0] div_idx;
    reg [3:0] emit_idx;
    reg [1:0] prefix_idx;
    reg leading_zero;
    reg [3:0] digits [0:9];

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            ascii <= 8'h20;
            valid <= 1'b0;
            busy <= 1'b0;
            div_value <= 32'd0;
            div_idx <= 4'd0;
            emit_idx <= 4'd0;
            prefix_idx <= 2'd0;
            leading_zero <= 1'b1;
            for (i = 0; i < 10; i = i + 1)
                digits[i] <= 4'd0;
        end else begin
            valid <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        busy <= 1'b1;
                        div_value <= value;
                        div_idx <= 4'd0;
                        state <= S_DIVIDE;
                    end
                end

                S_DIVIDE: begin
                    digits[div_idx] <= div_value % 32'd10;
                    div_value <= div_value / 32'd10;
                    if (div_idx == 4'd9) begin
                        prefix_idx <= 2'd0;
                        state <= S_PREFIX;
                    end else begin
                        div_idx <= div_idx + 4'd1;
                    end
                end

                S_PREFIX: begin
                    valid <= 1'b1;
                    case (prefix_idx)
                        2'd0: ascii <= 8'h0A;
                        2'd1: ascii <= " ";
                        2'd2: ascii <= "=";
                        default: ascii <= " ";
                    endcase
                    if (prefix_idx == 2'd3) begin
                        emit_idx <= 4'd9;
                        leading_zero <= 1'b1;
                        state <= S_DIGITS;
                    end else begin
                        prefix_idx <= prefix_idx + 2'd1;
                    end
                end

                S_DIGITS: begin
                    if (leading_zero && (emit_idx != 4'd0) && (digits[emit_idx] == 4'd0)) begin
                        emit_idx <= emit_idx - 4'd1;
                    end else begin
                        valid <= 1'b1;
                        ascii <= "0" + digits[emit_idx];
                        leading_zero <= 1'b0;
                        if (emit_idx == 4'd0)
                            state <= S_TRAIL_NL;
                        else
                            emit_idx <= emit_idx - 4'd1;
                    end
                end

                S_TRAIL_NL: begin
                    ascii <= 8'h0A;
                    valid <= 1'b1;
                    busy <= 1'b0;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
