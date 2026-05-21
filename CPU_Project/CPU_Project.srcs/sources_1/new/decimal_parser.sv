`timescale 1ns / 1ps

module decimal_parser #(
    parameter MAX_LENGTH = 1023,
    parameter TEXT_COLS = 80
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [7:0]  chars [0:MAX_LENGTH-1],
    input  wire [11:0] length,
    output reg         busy,
    output reg         done,
    output reg         parse_ok,
    output reg  [31:0] num_n,
    output reg  [31:0] num_a,
    output reg  [31:0] num_b
);

    localparam S_IDLE = 1'b0;
    localparam S_SCAN = 1'b1;

    reg state;
    reg [11:0] idx;
    reg [11:0] end_idx;
    reg [1:0]  field_count;
    reg [31:0] acc;
    reg        sign;
    reg        in_token;
    reg        has_digit;
    reg        invalid;

    wire [7:0] current_char = chars[idx];
    wire current_digit = (current_char >= "0") && (current_char <= "9");
    wire current_space = (current_char == " ");
    wire current_minus = (current_char == "-");
    wire [31:0] token_value = sign ? (~acc + 32'd1) : acc;

    function [11:0] current_line_start;
        input [11:0] pos;
        begin
            current_line_start = (pos / TEXT_COLS) * TEXT_COLS;
        end
    endfunction

    task commit_token;
        begin
            if (!has_digit) begin
                invalid <= 1'b1;
            end else begin
                case (field_count)
                    2'd0: num_n <= token_value;
                    2'd1: num_a <= token_value;
                    2'd2: num_b <= token_value;
                    default: invalid <= 1'b1;
                endcase
                if (field_count < 2'd3)
                    field_count <= field_count + 2'd1;
                else
                    invalid <= 1'b1;
            end
            acc <= 32'd0;
            sign <= 1'b0;
            in_token <= 1'b0;
            has_digit <= 1'b0;
        end
    endtask

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            busy <= 1'b0;
            done <= 1'b0;
            parse_ok <= 1'b0;
            num_n <= 32'd0;
            num_a <= 32'd0;
            num_b <= 32'd0;
            idx <= 12'd0;
            end_idx <= 12'd0;
            field_count <= 2'd0;
            acc <= 32'd0;
            sign <= 1'b0;
            in_token <= 1'b0;
            has_digit <= 1'b0;
            invalid <= 1'b0;
        end else begin
            done <= 1'b0;
            parse_ok <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        state <= S_SCAN;
                        busy <= 1'b1;
                        idx <= current_line_start(length);
                        end_idx <= length;
                        field_count <= 2'd0;
                        acc <= 32'd0;
                        sign <= 1'b0;
                        in_token <= 1'b0;
                        has_digit <= 1'b0;
                        invalid <= 1'b0;
                    end
                end

                S_SCAN: begin
                    if (idx >= end_idx) begin
                        if (in_token)
                            commit_token();
                        done <= 1'b1;
                        parse_ok <= !invalid && ((field_count == 2'd3) || (in_token && has_digit && (field_count == 2'd2)));
                        busy <= 1'b0;
                        state <= S_IDLE;
                    end else begin
                        idx <= idx + 12'd1;
                        if (current_digit) begin
                            if (field_count == 2'd3)
                                invalid <= 1'b1;
                            in_token <= 1'b1;
                            has_digit <= 1'b1;
                            acc <= (acc * 32'd10) + (current_char - "0");
                        end else if (current_minus && !in_token) begin
                            if (field_count == 2'd3)
                                invalid <= 1'b1;
                            in_token <= 1'b1;
                            sign <= 1'b1;
                            acc <= 32'd0;
                            has_digit <= 1'b0;
                        end else if (current_space) begin
                            if (in_token)
                                commit_token();
                        end else begin
                            invalid <= 1'b1;
                        end
                    end
                end
            endcase
        end
    end

endmodule
