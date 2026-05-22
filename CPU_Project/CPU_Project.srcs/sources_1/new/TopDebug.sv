`timescale 1ns / 1ps

module TopDebug(
    input  clk,       // 100MHz System Clock
    input  rst_n_bottom,     // Hardware Reset Button (Active Low)
    input  uart_rx,
    input  ps2_clk,
    input  ps2_data,

    output wire [3:0] vga_red,
    output wire [3:0] vga_green,
    output wire [3:0] vga_blue,
    output wire [7:0] big_led,
    output wire [7:0] small_led,
    output vga_hsync,
    output vga_vsync,
    output uart_tx
);

    wire rst_n;
    parameter VGA_LENGTH = 1023;
    assign rst_n = rst_n_bottom;
    wire [11:0] char_length;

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
    wire [7:0]  scan_code;
    wire        scan_ready;
    wire [7:0]  ascii_char;
    wire [7:0]  vga_chars [0:VGA_LENGTH-1];

    assign vga_chars[0] = 65; // ASCII 'A' for testing
    assign vga_chars[1] = 66; // ASCII 'B' for testing
    assign vga_chars[2] = 67; // ASCII 'C' for testing
    assign char_length = 12'd3;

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
    cpu_top_pipeline u_cpu (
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

        .dbg_pc        (dbg_pc),
        .rst_led_debug (big_led[0]),
        .imem_dbg_led  (small_led[0])
    );

    // 5. VGA Controller (Runs at 25MHz)
    vga_640x480 #(
        .MAX_LENGTH(VGA_LENGTH)
    )
    u_vga (
        .vga_clk         (cpu_clk),
        .rst_n           (rst_n),
        .char_ascii_code (vga_chars),
        .char_length     (char_length),
        .vga_red         (vga_red),
        .vga_green       (vga_green),
        .vga_blue        (vga_blue),
        .vga_hsync       (vga_hsync),
        .vga_vsync       (vga_vsync)
    );

    // 6. Keyboard
    ps2_keyboard u_keyboard (
        .clk        (clk),
        .rst_n      (rst_n),
        .ps2_clk    (ps2_clk),
        .ps2_data   (ps2_data),
        .scan_code  (scan_code),
        .scan_ready (scan_ready)
    );

    scan_to_ascii u_scan_to_ascii (
        .clk         (clk),
        .rst_n       (rst_n),
        .scan_code   (scan_code),
        .scan_ready  (scan_ready),
        .ascii_code  (ascii_char),
        .ascii_valid ()
    );

endmodule
