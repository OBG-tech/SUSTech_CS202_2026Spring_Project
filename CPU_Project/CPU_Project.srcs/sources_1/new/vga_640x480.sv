`timescale 1ns / 1ps

module vga_640x480 #(
    parameter MAX_LENGTH = 1
)(
    input  wire        vga_clk,
    input  wire        rst_n,
    input  wire [7:0]  char_ascii_code,
    input  wire [11:0] char_length,
    output wire [6:0]  char_col,
    output wire [4:0]  char_row,
    output wire [11:0] char_index,

    output reg         vga_hsync,
    output reg         vga_vsync,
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
    reg [1:0] pixel_div;

    wire pixel_tick = (pixel_div == 2'd3);
    wire video_active;
    wire [7:0] current_ascii;
    wire [7:0] font_bits;
    wire [2:0] font_bit;
    wire pixel_on;

    assign video_active = (h_cnt < H_ACTIVE) && (v_cnt < V_ACTIVE);
    assign char_col = h_cnt[9:3];
    assign char_row = v_cnt[8:4];
    assign char_index = {1'b0, char_row, 6'b0} + {3'b000, char_row, 4'b0} + {5'b00000, char_col};
    assign font_bit = 3'd7 - h_cnt[2:0];
    assign pixel_on = video_active && font_bits[font_bit];

    assign current_ascii = ((char_index < MAX_LENGTH) && (char_index < char_length)) ? char_ascii_code : 8'h20;

    char_font_rom u_char_font_rom (
        .ascii_code(current_ascii[6:0]),
        .row(v_cnt[3:0]),
        .font_row(font_bits)
    );

    always @(posedge vga_clk or negedge rst_n) begin
        if (!rst_n) begin
            pixel_div <= 2'd0;
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
            vga_hsync <= 1'b1;
            vga_vsync <= 1'b1;
            vga_red <= 4'h0;
            vga_green <= 4'h0;
            vga_blue <= 4'h0;
        end else begin
            pixel_div <= pixel_div + 2'd1;

            if (pixel_tick) begin
                vga_hsync <= ~((h_cnt >= H_ACTIVE + H_FRONT) &&
                               (h_cnt <  H_ACTIVE + H_FRONT + H_SYNC));
                vga_vsync <= ~((v_cnt >= V_ACTIVE + V_FRONT) &&
                               (v_cnt <  V_ACTIVE + V_FRONT + V_SYNC));

                if (pixel_on) begin
                    vga_red <= 4'hF;
                    vga_green <= 4'hF;
                    vga_blue <= 4'hF;
                end else begin
                    vga_red <= 4'h0;
                    vga_green <= 4'h0;
                    vga_blue <= 4'h0;
                end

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
    end

endmodule
