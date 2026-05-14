`timescale 1ns / 1ps

module UartDebugModule(
    input        clk,       // 100MHz system clock
    input        rst_n,      // Active-low reset
    
    // Physical UART pins
    input        uart_rx,
    output       uart_tx,

    // CPU Control signals
    output       cpu_halt,
    output       cpu_step,
    output       cpu_reset,

    // Debug signals to CPU
    output [4:0]  dbg_reg_addr,
    input  [31:0] dbg_reg_data,

    output        inst_dbg_en,
    output        inst_wr_en,
    output [31:0] inst_dbg_addr,
    output [31:0] inst_wr_data,
    input  [31:0] inst_rd_data,

    output        dmem_dbg_en,
    output        dmem_wr_en,
    output [31:0] dmem_dbg_addr,
    output [31:0] dmem_wr_data,
    input  [31:0] dmem_rd_data,

    input  [31:0] dbg_pc
);

    wire [7:0] rx_data;
    wire       rx_valid;
    wire [7:0] tx_data;
    wire       tx_start;
    wire       tx_busy;

    // 1. UART Receiver
    UartRx #(
        .CLK_FREQ(100000000),
        .BAUD_RATE(115200)
    ) u_rx (
        .clk      (clk),
        .rst_n    (rst_n),
        .rx       (uart_rx),
        .data     (rx_data),
        .valid    (rx_valid)
    );

    // 2. UART Transmitter
    UartTx #(
        .CLK_FREQ(100000000),
        .BAUD_RATE(115200)
    ) u_tx (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx       (uart_tx),
        .data     (tx_data),
        .start    (tx_start),
        .busy     (tx_busy)
    );

    // 3. Debug Controller (The Brain)
    DebugController u_debug_controller (
        .clk           (clk),
        .rst_n         (rst_n),
        
        .rx_data       (rx_data),
        .rx_valid      (rx_valid),
        .tx_data       (tx_data),
        .tx_start      (tx_start),
        .tx_busy       (tx_busy),

        .cpu_halt      (cpu_halt),
        .cpu_step      (cpu_step),
        .cpu_reset     (cpu_reset),

        .dbg_reg_addr  (dbg_reg_addr),
        .dbg_reg_data  (dbg_reg_data),

        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),

        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (dmem_rd_data),

        .dbg_pc        (dbg_pc)
    );

endmodule
