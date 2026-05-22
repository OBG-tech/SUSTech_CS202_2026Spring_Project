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
    parameter TEXT_COLS = 80;
    parameter TEXT_ROWS = 30;
    parameter VGA_LENGTH = TEXT_COLS * TEXT_ROWS;
    localparam [11:0] VGA_CAPACITY = VGA_LENGTH;
    assign rst_n = rst_n_bottom;
    wire [11:0] char_length;
    reg [4:0]  top_row;
    reg [4:0]  write_row;
    reg [6:0]  write_col;
    assign char_length = VGA_CAPACITY;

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
    wire        ascii_valid;
    (* ram_style = "distributed" *) reg [7:0] vga_chars [0:VGA_LENGTH-1];
    reg [6:0] line_len [0:TEXT_ROWS-1];

    function [11:0] row_base;
        input [4:0] row;
        begin
            row_base = {1'b0, row, 6'b0} + {3'b000, row, 4'b0};
        end
    endfunction

    wire [5:0] write_row_sum = top_row + write_row;
    wire [4:0] write_phys_row = (write_row_sum >= TEXT_ROWS) ?
                                (write_row_sum - TEXT_ROWS) :
                                write_row_sum[4:0];
    wire [5:0] next_write_row_sum = top_row + write_row + 6'd1;
    wire [4:0] next_write_phys_row = (next_write_row_sum >= TEXT_ROWS) ?
                                     (next_write_row_sum - TEXT_ROWS) :
                                     next_write_row_sum[4:0];
    wire [4:0] next_top_row = (top_row == TEXT_ROWS - 1) ? 5'd0 : top_row + 5'd1;
    wire [4:0] prev_write_row = (write_row == 5'd0) ? 5'd0 : write_row - 5'd1;
    wire [5:0] prev_write_row_sum = top_row + prev_write_row;
    wire [4:0] prev_write_phys_row = (prev_write_row_sum >= TEXT_ROWS) ?
                                     (prev_write_row_sum - TEXT_ROWS) :
                                     prev_write_row_sum[4:0];
    wire [6:0] prev_line_len = line_len[prev_write_phys_row];
    wire [11:0] write_addr = row_base(write_phys_row) + write_col;

    integer line_i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            top_row <= 5'd0;
            write_row <= 5'd0;
            write_col <= 7'd0;
            for (line_i = 0; line_i < TEXT_ROWS; line_i = line_i + 1)
                line_len[line_i] <= 7'd0;
        end else if (ascii_valid) begin
            if (ascii_char == 8'h08) begin
                if (write_col != 7'd0) begin
                    write_col <= write_col - 7'd1;
                    line_len[write_phys_row] <= write_col - 7'd1;
                end else if (write_row != 5'd0) begin
                    write_row <= write_row - 5'd1;
                    if (prev_line_len != 7'd0) begin
                        write_col <= prev_line_len - 7'd1;
                        line_len[prev_write_phys_row] <= prev_line_len - 7'd1;
                    end else begin
                        write_col <= 7'd0;
                    end
                end
            end else if (ascii_char == 8'h0A) begin
                if (write_row == TEXT_ROWS - 1) begin
                    top_row <= next_top_row;
                    write_row <= TEXT_ROWS - 1;
                    write_col <= 7'd0;
                    line_len[top_row] <= 7'd0;
                end else begin
                    write_row <= write_row + 5'd1;
                    write_col <= 7'd0;
                    line_len[next_write_phys_row] <= 7'd0;
                end
            end else begin
                vga_chars[write_addr] <= ascii_char;
                line_len[write_phys_row] <= write_col + 7'd1;

                if (write_col == TEXT_COLS - 1) begin
                    write_col <= 7'd0;
                    if (write_row == TEXT_ROWS - 1) begin
                        top_row <= next_top_row;
                        write_row <= TEXT_ROWS - 1;
                        line_len[top_row] <= 7'd0;
                    end else begin
                        write_row <= write_row + 5'd1;
                        line_len[next_write_phys_row] <= 7'd0;
                    end
                end else begin
                    write_col <= write_col + 7'd1;
                end
            end
        end
    end

    //keyboard input debug
    reg scan_seen;

  always @(posedge clk or negedge rst_n) begin
      if (!rst_n)
          scan_seen <= 1'b0;
      else if (scan_ready)
          scan_seen <= 1'b1;
  end

  assign big_led[3] = scan_seen;
  assign small_led[7:0] = scan_code;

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

        .dbg_pc        (dbg_pc),
        .rst_led_debug (big_led[0]),
        .imem_dbg_led  (big_led[7])
    );

    // 5. VGA Controller (Runs at 25MHz)
    wire [6:0] vga_char_col;
    wire [4:0] vga_char_row;
    wire [11:0] vga_char_index;
    wire [5:0] read_row_sum = top_row + vga_char_row;
    wire [4:0] read_phys_row = (read_row_sum >= TEXT_ROWS) ?
                               (read_row_sum - TEXT_ROWS) :
                               read_row_sum[4:0];
    wire [11:0] read_addr = row_base(read_phys_row) + vga_char_col;
    wire [7:0] vga_char_ascii = (vga_char_col < line_len[read_phys_row]) ? vga_chars[read_addr] : 8'h20;

    vga_640x480 #(
        .MAX_LENGTH(VGA_LENGTH)
    )
    u_vga (
        .vga_clk         (cpu_clk),
        .rst_n           (rst_n),
        .char_ascii_code (vga_char_ascii),
        .char_length     (char_length),
        .char_col        (vga_char_col),
        .char_row        (vga_char_row),
        .char_index      (vga_char_index),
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
        .ascii_valid (ascii_valid)
    );

endmodule
