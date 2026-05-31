`timescale 1ns / 1ps

module hex_serializer(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] value,
    input  wire [31:0] cycle_delta,
    output reg  [7:0]  ascii,
    output reg         valid,
    output reg         busy
);

    localparam S_IDLE         = 3'd0;
    localparam S_PREFIX       = 3'd1;
    localparam S_DIGITS       = 3'd2;
    localparam S_SUFFIX       = 3'd3;
    localparam S_DELTA_DIGITS = 3'd4;
    localparam S_NEWLINE      = 3'd5;

    reg [2:0] state;
    reg [31:0] latched_value;
    reg [31:0] latched_cycle_delta;
    reg [2:0] prefix_idx;
    reg [2:0] suffix_idx;
    reg [2:0] emit_idx;
    reg leading_zero;

    wire [4:0] nibble_shift = {emit_idx, 2'b00};
    wire [31:0] current_value = (state == S_DELTA_DIGITS) ? latched_cycle_delta : latched_value;
    wire [3:0] current_nibble = (current_value >> nibble_shift) & 4'hF;

    function [7:0] nibble_ascii;
        input [3:0] nibble;
        begin
            if (nibble < 4'd10)
                nibble_ascii = "0" + nibble;
            else
                nibble_ascii = "A" + (nibble - 4'd10);
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            ascii <= 8'h20;
            valid <= 1'b0;
            busy <= 1'b0;
            latched_value <= 32'd0;
            latched_cycle_delta <= 32'd0;
            prefix_idx <= 3'd0;
            suffix_idx <= 3'd0;
            emit_idx <= 3'd0;
            leading_zero <= 1'b1;
        end else begin
            valid <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        busy <= 1'b1;
                        latched_value <= value;
                        latched_cycle_delta <= cycle_delta;
                        prefix_idx <= 3'd0;
                        suffix_idx <= 3'd0;
                        state <= S_PREFIX;
                    end
                end

                S_PREFIX: begin
                    valid <= 1'b1;
                    case (prefix_idx)
                        3'd0: ascii <= 8'h0A;
                        3'd1: ascii <= " ";
                        3'd2: ascii <= "=";
                        3'd3: ascii <= " ";
                        3'd4: ascii <= "0";
                        default: ascii <= "x";
                    endcase
                    if (prefix_idx == 3'd5) begin
                        emit_idx <= 3'd7;
                        leading_zero <= 1'b1;
                        state <= S_DIGITS;
                    end else begin
                        prefix_idx <= prefix_idx + 3'd1;
                    end
                end

                S_DIGITS: begin
                    if (leading_zero && (emit_idx != 3'd0) && (current_nibble == 4'd0)) begin
                        emit_idx <= emit_idx - 3'd1;
                    end else begin
                        valid <= 1'b1;
                        ascii <= nibble_ascii(current_nibble);
                        leading_zero <= 1'b0;
                        if (emit_idx == 3'd0) begin
                            suffix_idx <= 3'd0;
                            state <= S_SUFFIX;
                        end else begin
                            emit_idx <= emit_idx - 3'd1;
                        end
                    end
                end

                S_SUFFIX: begin
                    valid <= 1'b1;
                    case (suffix_idx)
                        3'd0: ascii <= " ";
                        3'd1: ascii <= "C";
                        3'd2: ascii <= "Y";
                        3'd3: ascii <= "C";
                        3'd4: ascii <= "=";
                        3'd5: ascii <= "0";
                        default: ascii <= "x";
                    endcase
                    if (suffix_idx == 3'd6) begin
                        emit_idx <= 3'd7;
                        leading_zero <= 1'b1;
                        state <= S_DELTA_DIGITS;
                    end else begin
                        suffix_idx <= suffix_idx + 3'd1;
                    end
                end

                S_DELTA_DIGITS: begin
                    if (leading_zero && (emit_idx != 3'd0) && (current_nibble == 4'd0)) begin
                        emit_idx <= emit_idx - 3'd1;
                    end else begin
                        valid <= 1'b1;
                        ascii <= nibble_ascii(current_nibble);
                        leading_zero <= 1'b0;
                        if (emit_idx == 3'd0)
                            state <= S_NEWLINE;
                        else
                            emit_idx <= emit_idx - 3'd1;
                    end
                end

                S_NEWLINE: begin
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
