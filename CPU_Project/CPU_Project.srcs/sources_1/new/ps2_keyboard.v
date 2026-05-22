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

    reg [7:0] ps2_clk_filter;
    reg [7:0] ps2_data_filter;
    reg       ps2_clk_stable;
    reg       ps2_data_stable;
    reg [2:0] ps2_clk_sync;
    reg [3:0] bit_count;
    reg [10:0] shift_reg;

    wire ps2_clk_fall;
    wire parity_ok;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ps2_clk_filter  <= 8'hFF;
            ps2_data_filter <= 8'hFF;
            ps2_clk_stable  <= 1'b1;
            ps2_data_stable <= 1'b1;
        end else begin
            ps2_clk_filter  <= {ps2_clk_filter[6:0], ps2_clk};
            ps2_data_filter <= {ps2_data_filter[6:0], ps2_data};

            if (&ps2_clk_filter)
                ps2_clk_stable <= 1'b1;
            else if (~|ps2_clk_filter)
                ps2_clk_stable <= 1'b0;

            if (&ps2_data_filter)
                ps2_data_stable <= 1'b1;
            else if (~|ps2_data_filter)
                ps2_data_stable <= 1'b0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            ps2_clk_sync <= 3'b111;
        else
            ps2_clk_sync <= {ps2_clk_sync[1:0], ps2_clk_stable};
    end

    assign ps2_clk_fall = ps2_clk_sync[2:1] == 2'b10;
    assign parity_ok = ^{shift_reg[9:2], shift_reg[10]};

    // 接收 11 位 PS/2 数据帧：start, data[0:7], odd parity, stop
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bit_count  <= 4'd0;
            shift_reg  <= 11'd0;
            scan_code  <= 8'd0;
            scan_ready <= 1'b0;
        end else begin
            scan_ready <= 1'b0;

            if (ps2_clk_fall) begin
                shift_reg <= {ps2_data_stable, shift_reg[10:1]};

                if (bit_count == 4'd10) begin
                    bit_count <= 4'd0;

                    if ((shift_reg[1] == 1'b0) && ps2_data_stable && parity_ok) begin
                        scan_code  <= shift_reg[9:2];
                        scan_ready <= 1'b1;
                    end
                end else begin
                    bit_count <= bit_count + 1'b1;
                end
            end
        end
    end

endmodule
