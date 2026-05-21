`timescale 1ns / 1ps

module char_buffer #(
    parameter MAX_LENGTH = 1023,
    parameter TEXT_COLS = 80
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  kb_ascii,
    input  wire        kb_valid,
    input  wire        kb_enter_pulse,
    input  wire [7:0]  res_ascii,
    input  wire        res_valid,
    output reg  [7:0]  chars [0:MAX_LENGTH-1],
    output reg  [11:0] length
);

    localparam [11:0] MAX_LENGTH_12 = MAX_LENGTH;

    integer i;
    reg [11:0] newline_pos;

    function [11:0] next_line;
        input [11:0] pos;
        reg [11:0] raw;
        begin
            raw = ((pos + TEXT_COLS - 1) / TEXT_COLS) * TEXT_COLS;
            if (raw > MAX_LENGTH_12)
                next_line = MAX_LENGTH_12;
            else
                next_line = raw;
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            length <= 12'd0;
            for (i = 0; i < MAX_LENGTH; i = i + 1)
                chars[i] <= 8'h20;
        end else begin
            if (res_valid) begin
                if (res_ascii == 8'h0A) begin
                    newline_pos = next_line(length);
                    for (i = 0; i < MAX_LENGTH; i = i + 1) begin
                        if ((i >= length) && (i < newline_pos))
                            chars[i] <= 8'h20;
                    end
                    length <= newline_pos;
                end else if (length < MAX_LENGTH_12) begin
                    chars[length] <= res_ascii;
                    length <= length + 12'd1;
                end
            end else if (kb_enter_pulse) begin
                newline_pos = next_line(length);
                for (i = 0; i < MAX_LENGTH; i = i + 1) begin
                    if ((i >= length) && (i < newline_pos))
                        chars[i] <= 8'h20;
                end
                length <= newline_pos;
            end else if (kb_valid && (length < MAX_LENGTH_12)) begin
                chars[length] <= kb_ascii;
                length <= length + 12'd1;
            end
        end
    end

endmodule
