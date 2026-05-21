`timescale 1ns / 1ps

module TopDebug(
    input  clk,       // 100MHz System Clock
    input  rst_n_bottom,     // Hardware Reset Button (Active Low)
    input  uart_rx,
    input  ps2_clk,
    input  ps2_data,
    input  [7:0] big_switch,
    input  [7:0] small_switch,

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

    wire sel = big_switch[0];
    assign big_led[1] = sel;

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

    wire        uart_cpu_halt;
    wire        uart_cpu_step;
    wire        uart_cpu_reset;
    wire [4:0]  uart_dbg_reg_addr;
    wire        uart_dmem_dbg_en;
    wire        uart_dmem_wr_en;
    wire [31:0] uart_dmem_dbg_addr;
    wire [31:0] uart_dmem_wr_data;

    wire        runner_cpu_halt;
    wire        runner_cpu_step;
    wire        runner_cpu_reset;
    wire [4:0]  runner_dbg_reg_addr;
    wire        runner_dmem_dbg_en;
    wire        runner_dmem_wr_en;
    wire [31:0] runner_dmem_dbg_addr;
    wire [31:0] runner_dmem_wr_data;

    assign cpu_halt      = sel ? runner_cpu_halt      : uart_cpu_halt;
    assign cpu_step      = sel ? runner_cpu_step      : uart_cpu_step;
    assign cpu_reset     = sel ? runner_cpu_reset     : uart_cpu_reset;
    assign dbg_reg_addr  = sel ? runner_dbg_reg_addr  : uart_dbg_reg_addr;
    assign dmem_dbg_en   = sel ? runner_dmem_dbg_en   : uart_dmem_dbg_en;
    assign dmem_wr_en    = sel ? runner_dmem_wr_en    : uart_dmem_wr_en;
    assign dmem_dbg_addr = sel ? runner_dmem_dbg_addr : uart_dmem_dbg_addr;
    assign dmem_wr_data  = sel ? runner_dmem_wr_data  : uart_dmem_wr_data;

    // 3. UART Debug Module (Runs at 100MHz)
    UartDebugModule u_uart_debug (
        .clk           (clk),
        .rst_n         (rst_n),
        .uart_rx       (uart_rx),
        .uart_tx       (uart_tx),

        .cpu_halt      (uart_cpu_halt),
        .cpu_step      (uart_cpu_step),
        .cpu_reset     (uart_cpu_reset),

        .dbg_reg_addr  (uart_dbg_reg_addr),
        .dbg_reg_data  (dbg_reg_data),

        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),

        .dmem_dbg_en   (uart_dmem_dbg_en),
        .dmem_wr_en    (uart_dmem_wr_en),
        .dmem_dbg_addr (uart_dmem_dbg_addr),
        .dmem_wr_data  (uart_dmem_wr_data),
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
        .imem_dbg_led  (small_led[0])
    );

    // 5. Keyboard input path
    wire [7:0] scan_code;
    wire       scan_ready;
    wire [7:0] ascii_char;
    wire       ascii_valid;
    wire       enter_pulse;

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
        .ascii_valid (ascii_valid),
        .enter_pulse (enter_pulse)
    );

    // 6. Keyboard/VGA local runner
    wire [7:0]  kb_chars [0:VGA_LENGTH-1];
    wire [11:0] kb_length;
    wire [7:0]  result_ascii;
    wire        result_valid;
    wire        parser_busy;
    wire        parse_done;
    wire        parse_ok;
    wire [31:0] num_n;
    wire [31:0] num_a;
    wire [31:0] num_b;
    wire        runner_busy;
    wire        runner_done_pulse;
    wire [31:0] runner_result;
    wire        bcd_busy;

    wire parser_start = sel && enter_pulse && !parser_busy && !runner_busy;
    wire runner_start = sel && parse_done && parse_ok && !runner_busy;

    char_buffer #(
        .MAX_LENGTH(VGA_LENGTH)
    ) u_char_buffer (
        .clk            (clk),
        .rst_n          (rst_n),
        .kb_ascii       (ascii_char),
        .kb_valid       (sel && ascii_valid),
        .kb_enter_pulse (sel && enter_pulse),
        .res_ascii      (result_ascii),
        .res_valid      (result_valid),
        .chars          (kb_chars),
        .length         (kb_length)
    );

    decimal_parser #(
        .MAX_LENGTH(VGA_LENGTH)
    ) u_decimal_parser (
        .clk      (clk),
        .rst_n    (rst_n),
        .start    (parser_start),
        .chars    (kb_chars),
        .length   (kb_length),
        .busy     (parser_busy),
        .done     (parse_done),
        .parse_ok (parse_ok),
        .num_n    (num_n),
        .num_a    (num_a),
        .num_b    (num_b)
    );

    local_diff_runner u_local_diff_runner (
        .clk            (clk),
        .rst_n          (rst_n),
        .enable         (sel),
        .start          (runner_start),
        .num_n          (num_n),
        .num_a          (num_a),
        .num_b          (num_b),
        .dmem_rd_data   (dmem_rd_data),
        .dbg_reg_data   (dbg_reg_data),
        .dbg_pc         (dbg_pc),
        .busy           (runner_busy),
        .done_pulse     (runner_done_pulse),
        .result         (runner_result),
        .cpu_halt       (runner_cpu_halt),
        .cpu_reset      (runner_cpu_reset),
        .cpu_step       (runner_cpu_step),
        .dbg_reg_addr   (runner_dbg_reg_addr),
        .dmem_dbg_en    (runner_dmem_dbg_en),
        .dmem_wr_en     (runner_dmem_wr_en),
        .dmem_dbg_addr  (runner_dmem_dbg_addr),
        .dmem_wr_data   (runner_dmem_wr_data)
    );

    bcd_serializer u_bcd_serializer (
        .clk   (clk),
        .rst_n (rst_n),
        .start (runner_done_pulse),
        .value (runner_result),
        .ascii (result_ascii),
        .valid (result_valid),
        .busy  (bcd_busy)
    );

    // 7. VGA Controller (Runs at 25MHz)
    wire [7:0]  uart_mode_chars [0:VGA_LENGTH-1];
    wire [7:0]  vga_chars_final [0:VGA_LENGTH-1];
    wire [11:0] vga_length_final;

    genvar gi;
    generate
        for (gi = 0; gi < VGA_LENGTH; gi = gi + 1) begin : gen_vga_chars
            if (gi == 0) begin
                assign uart_mode_chars[gi] = "U";
            end else if (gi == 1) begin
                assign uart_mode_chars[gi] = "A";
            end else if (gi == 2) begin
                assign uart_mode_chars[gi] = "R";
            end else if (gi == 3) begin
                assign uart_mode_chars[gi] = "T";
            end else if (gi == 4) begin
                assign uart_mode_chars[gi] = " ";
            end else if (gi == 5) begin
                assign uart_mode_chars[gi] = "M";
            end else if (gi == 6) begin
                assign uart_mode_chars[gi] = "O";
            end else if (gi == 7) begin
                assign uart_mode_chars[gi] = "D";
            end else if (gi == 8) begin
                assign uart_mode_chars[gi] = "E";
            end else begin
                assign uart_mode_chars[gi] = 8'h20;
            end

            assign vga_chars_final[gi] = sel ? kb_chars[gi] : uart_mode_chars[gi];
        end
    endgenerate

    assign vga_length_final = sel ? kb_length : 12'd9;

    vga_640x480 #(
        .MAX_LENGTH(VGA_LENGTH)
    ) u_vga (
        .vga_clk         (cpu_clk),
        .rst_n           (rst_n),
        .char_ascii_code (vga_chars_final),
        .char_length     (vga_length_final),
        .vga_red         (vga_red),
        .vga_green       (vga_green),
        .vga_blue        (vga_blue),
        .vga_hsync       (vga_hsync),
        .vga_vsync       (vga_vsync)
    );

endmodule
