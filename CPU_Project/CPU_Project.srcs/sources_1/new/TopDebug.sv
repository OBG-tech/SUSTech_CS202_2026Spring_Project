`timescale 1ns / 1ps

module TopDebug(
    input  clk,       // 100MHz System Clock
    input  rst_n,     // Hardware Reset Button (Active Low)
    input  uart_rx,
    output uart_tx
);

    // 1. Clock Divider (100MHz -> 25MHz)
    wire cpu_clk;
    ClockDivider #(
        .period(4)
    ) u_clk_div (
        .clk(clk),
        .rst_n(rst_n),
        .clk_out(cpu_clk)
    );

    // 2. Debug Interconnect Signals
    wire        cpu_halt;
    wire        cpu_step;
    wire        cpu_reset;
    wire [4:0]  dbg_reg_addr;
    wire [31:0] dbg_reg_data;
    wire        inst_dbg_en;
    wire        inst_wr_en;
    wire [31:0] inst_dbg_addr;
    wire [31:0] inst_wr_data;
    wire [31:0] inst_rd_data;
    wire        dmem_dbg_en;
    wire        dmem_wr_en;
    wire [31:0] dmem_dbg_addr;
    wire [31:0] dmem_wr_data;
    wire [31:0] dmem_rd_data;
    wire [31:0] dbg_pc;

    // 3. UART Debug Module (Runs at 100MHz)
    UartDebugModule u_uart_debug (
        .clk           (clk),
        .rst_n         (rst_n),
        .uart_rx       (uart_rx),
        .uart_tx       (uart_tx),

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

    // 4. CPU Top (Runs at CPU Clock)
    cpu_top u_cpu (
        .clk           (cpu_clk),
        .rst_n         (rst_n),
        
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
