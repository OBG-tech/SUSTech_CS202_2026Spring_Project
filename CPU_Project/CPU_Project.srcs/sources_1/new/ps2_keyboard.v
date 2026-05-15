`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/15 20:56:58
// Design Name: 
// Module Name: ps2_keyboard
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module ps2_keyboard (
    input  wire clk,        // FPGA 系统时钟，例如 100MHz
    input  wire rst_n,
    input  wire ps2_clk,
    input  wire ps2_data,
    output reg  [7:0] scan_code,
    output reg        scan_ready
);

    reg [2:0] ps2_clk_sync;
    reg [3:0] bit_count;
    reg [10:0] shift_reg;

    wire ps2_clk_fall;

    // 同步 PS/2 时钟，检测下降沿
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            ps2_clk_sync <= 3'b111;
        else
            ps2_clk_sync <= {ps2_clk_sync[1:0], ps2_clk};
    end

    assign ps2_clk_fall = ps2_clk_sync[2:1] == 2'b10;

    // 接收 11 位 PS/2 数据帧
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bit_count  <= 4'd0;
            shift_reg  <= 11'd0;
            scan_code  <= 8'd0;
            scan_ready <= 1'b0;
        end else begin
            scan_ready <= 1'b0;

            if (ps2_clk_fall) begin
                shift_reg <= {ps2_data, shift_reg[10:1]};

                if (bit_count == 4'd10) begin
                    bit_count <= 4'd0;

                    // shift_reg[8:1] 是 8 位扫描码
                    scan_code  <= shift_reg[8:1];
                    scan_ready <= 1'b1;
                end else begin
                    bit_count <= bit_count + 1'b1;
                end
            end
        end
    end

endmodule
