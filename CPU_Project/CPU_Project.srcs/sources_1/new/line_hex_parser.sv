`timescale 1ns / 1ps

module line_hex_parser(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [6:0]  line_len,
    output reg  [6:0]  char_col,
    input  wire [7:0]  char_ascii,
    output reg         busy,
    output reg         done,
    output reg         parse_ok,
    output reg  [31:0] num_n,
    output reg  [31:0] num_a,
    output reg  [31:0] num_b
);

    localparam S_IDLE   = 2'd0;
    localparam S_SCAN   = 2'd1;
    localparam S_FINISH = 2'd2;

    reg [1:0] state;
    reg [6:0] idx;
    reg [6:0] scan_len;
    reg [2:0] field_count;
    reg [31:0] acc;
    reg in_token;
    reg has_digit;
    reg invalid;
    reg [3:0] digit_count;

    wire is_digit = (char_ascii >= "0") && (char_ascii <= "9");
    wire is_upper_hex = (char_ascii >= "A") && (char_ascii <= "F");
    wire is_lower_hex = (char_ascii >= "a") && (char_ascii <= "f");
    wire is_hex = is_digit || is_upper_hex || is_lower_hex;
    wire is_space = (char_ascii == " ");

    function [3:0] hex_value;
        input [7:0] ascii;
        begin
            if ((ascii >= "0") && (ascii <= "9"))
                hex_value = ascii - "0";
            else if ((ascii >= "A") && (ascii <= "F"))
                hex_value = ascii - "A" + 4'd10;
            else if ((ascii >= "a") && (ascii <= "f"))
                hex_value = ascii - "a" + 4'd10;
            else
                hex_value = 4'd0;
        end
    endfunction

    task commit_token;
        begin
            if (!has_digit) begin
                invalid <= 1'b1;
            end else begin
                case (field_count)
                    3'd0: num_n <= acc;
                    3'd1: num_a <= acc;
                    3'd2: num_b <= acc;
                    default: invalid <= 1'b1;
                endcase

                if (field_count < 3'd3)
                    field_count <= field_count + 3'd1;
                else
                    invalid <= 1'b1;
            end

            acc <= 32'd0;
            in_token <= 1'b0;
            has_digit <= 1'b0;
            digit_count <= 4'd0;
        end
    endtask

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            idx <= 7'd0;
            scan_len <= 7'd0;
            char_col <= 7'd0;
            busy <= 1'b0;
            done <= 1'b0;
            parse_ok <= 1'b0;
            num_n <= 32'd0;
            num_a <= 32'd0;
            num_b <= 32'd0;
            field_count <= 3'd0;
            acc <= 32'd0;
            in_token <= 1'b0;
            has_digit <= 1'b0;
            invalid <= 1'b0;
            digit_count <= 4'd0;
        end else begin
            done <= 1'b0;
            parse_ok <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        busy <= 1'b1;
                        idx <= 7'd0;
                        scan_len <= line_len;
                        char_col <= 7'd0;
                        field_count <= 3'd0;
                        acc <= 32'd0;
                        in_token <= 1'b0;
                        has_digit <= 1'b0;
                        invalid <= 1'b0;
                        digit_count <= 4'd0;
                        num_n <= 32'd0;
                        num_a <= 32'd0;
                        num_b <= 32'd0;
                        state <= S_SCAN;
                    end
                end

                S_SCAN: begin
                    if (idx >= scan_len) begin
                        if (in_token)
                            commit_token();
                        state <= S_FINISH;
                    end else begin
                        idx <= idx + 7'd1;
                        char_col <= idx + 7'd1;

                        if (is_hex) begin
                            if (field_count >= 3'd3)
                                invalid <= 1'b1;
                            in_token <= 1'b1;
                            has_digit <= 1'b1;
                            if (digit_count == 4'd8) begin
                                invalid <= 1'b1;
                            end else begin
                                acc <= {acc[27:0], hex_value(char_ascii)};
                                digit_count <= digit_count + 4'd1;
                            end
                        end else if (is_space) begin
                            if (in_token)
                                commit_token();
                        end else begin
                            invalid <= 1'b1;
                        end
                    end
                end

                S_FINISH: begin
                    done <= 1'b1;
                    parse_ok <= !invalid && (field_count == 3'd3);
                    busy <= 1'b0;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
