`timescale 1ns / 1ps

module vga_640x480 #(
    parameter DATA_LENGTH = 1
)(
    input  wire        vga_clk,
    input  wire        rst_n,
    input  wire [7:0]  char_ascii_code [DATA_LENGTH-1:0],

    output wire        vga_hsync,
    output wire        vga_vsync,
    output reg  [3:0]  vga_red,
    output reg  [3:0]  vga_green,
    output reg  [3:0]  vga_blue
);

    localparam H_ACTIVE = 640;
    localparam H_FRONT  = 16;
    localparam H_SYNC   = 96;
    localparam H_BACK   = 48;
    localparam H_TOTAL  = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

    localparam V_ACTIVE = 480;
    localparam V_FRONT  = 10;
    localparam V_SYNC   = 2;
    localparam V_BACK   = 33;
    localparam V_TOTAL  = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

    localparam TEXT_COLS = 80;

    reg [9:0] h_cnt;
    reg [9:0] v_cnt;

    wire video_active;
    wire [6:0] char_col;
    wire [4:0] char_row;
    wire [11:0] char_index;
    wire [7:0] current_ascii;
    wire [7:0] font_bits;
    wire [2:0] font_bit;
    wire pixel_on;

    assign video_active = (h_cnt < H_ACTIVE) && (v_cnt < V_ACTIVE);
    assign char_col = h_cnt[9:3];
    assign char_row = v_cnt[8:4];
    assign char_index = char_row * TEXT_COLS + char_col;
    assign font_bit = 3'd7 - h_cnt[2:0];
    assign pixel_on = video_active && font_bits[font_bit];

    generate
        if (DATA_LENGTH == 1) begin : single_char
            assign current_ascii = (char_index == 12'd0) ? char_ascii_code[0] : 8'h20;
        end else begin : multi_char
            assign current_ascii = (char_index < DATA_LENGTH) ? char_ascii_code[char_index] : 8'h20;
        end
    endgenerate

    char_font_rom u_char_font_rom (
        .ascii_code(current_ascii[6:0]),
        .row(v_cnt[3:0]),
        .font_row(font_bits)
    );

    always @(posedge vga_clk or negedge rst_n) begin
        if (!rst_n) begin
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
        end else begin
            if (h_cnt == H_TOTAL - 1) begin
                h_cnt <= 10'd0;

                if (v_cnt == V_TOTAL - 1)
                    v_cnt <= 10'd0;
                else
                    v_cnt <= v_cnt + 10'd1;
            end else begin
                h_cnt <= h_cnt + 10'd1;
            end
        end
    end

    assign vga_hsync = ~((h_cnt >= H_ACTIVE + H_FRONT) &&
                         (h_cnt <  H_ACTIVE + H_FRONT + H_SYNC));

    assign vga_vsync = ~((v_cnt >= V_ACTIVE + V_FRONT) &&
                         (v_cnt <  V_ACTIVE + V_FRONT + V_SYNC));

    always @(*) begin
        if (pixel_on) begin
            vga_red   = 4'hF;
            vga_green = 4'hF;
            vga_blue  = 4'hF;
        end else begin
            vga_red   = 4'h0;
            vga_green = 4'h0;
            vga_blue  = 4'h0;
        end
    end

endmodule
