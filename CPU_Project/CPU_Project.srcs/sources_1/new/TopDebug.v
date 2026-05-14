`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/14 15:06:55
// Design Name: 
// Module Name: TopDebug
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


module TopDebug(
    input        clk,
    input        rst_n_bottom,
    input        uart_rx,
    output       uart_tx
    );

    wire [7:0] rx_data;
    wire rx_valid;

    UartRx uart_rx_inst (
        .clk(clk),
        .rst_n(rst_n_bottom),
        .rx_pin(uart_rx),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    reg [7:0] tx_data;





endmodule
