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
    reg [2:0] rst_sync = 3'b000;
    parameter TEXT_COLS = 80;
    parameter TEXT_ROWS = 30;
    parameter VGA_LENGTH = TEXT_COLS * TEXT_ROWS;
    localparam [11:0] VGA_CAPACITY = VGA_LENGTH;

    always @(posedge clk or negedge rst_n_bottom) begin
        if (!rst_n_bottom)
            rst_sync <= 3'b000;
        else
            rst_sync <= {rst_sync[1:0], 1'b1};
    end
    assign rst_n = rst_sync[2];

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

    // 2. Debug interconnect signals
    // --- Shared control bus (from UART or local runner) ---
    wire        cpu_halt;
    wire        cpu_step;
    wire        cpu_reset;
    wire [4:0]  dbg_reg_addr;
    wire        inst_dbg_en;
    wire        inst_wr_en;
    wire [31:0] inst_dbg_addr;
    wire [31:0] inst_wr_data;
    wire        dmem_dbg_en;
    wire        dmem_wr_en;
    wire [31:0] dmem_dbg_addr;
    wire [31:0] dmem_wr_data;

    // --- Per-CPU output signals ---
    wire [31:0] single_dbg_reg_data, pipe_dbg_reg_data;
    wire [31:0] single_inst_rd_data, pipe_inst_rd_data;
    wire [31:0] single_dmem_rd_data, pipe_dmem_rd_data;
    wire [31:0] single_dbg_pc,       pipe_dbg_pc;
    wire        single_rst_led,      pipe_rst_led;
    wire        single_imem_led,     pipe_imem_led;
    wire [31:0] single_cycle_count,  pipe_cycle_count;

    // --- MUXed outputs (active CPU selected by cpu_sel) ---
    wire [31:0] dbg_reg_data;
    wire [31:0] inst_rd_data;
    wire [31:0] dmem_rd_data;
    wire [31:0] dbg_pc;
    wire        rst_led_debug;
    wire        imem_dbg_led;

    // --- UART debug signals ---
    wire        uart_cpu_halt;
    wire        uart_cpu_step;
    wire        uart_cpu_reset;
    wire [4:0]  uart_dbg_reg_addr;
    wire        uart_dmem_dbg_en;
    wire        uart_dmem_wr_en;
    wire [31:0] uart_dmem_dbg_addr;
    wire [31:0] uart_dmem_wr_data;

    // --- Local runner debug signals ---
    wire        runner_cpu_halt;
    wire        runner_cpu_step;
    wire        runner_cpu_reset;
    wire [4:0]  runner_dbg_reg_addr;
    wire        runner_dmem_dbg_en;
    wire        runner_dmem_wr_en;
    wire [31:0] runner_dmem_dbg_addr;
    wire [31:0] runner_dmem_wr_data;

    // --- Switch synchronizers ---
    reg [1:0]   big_switch0_sync;
    wire        local_mode = big_switch0_sync[1];
    reg [1:0]   big_switch1_sync;
    wire        cpu_sel = big_switch1_sync[1];  // 0=single-cycle, 1=pipeline

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            big_switch0_sync <= 2'b00;
            big_switch1_sync <= 2'b01;  // Default: pipeline
        end else begin
            big_switch0_sync <= {big_switch0_sync[0], big_switch[0]};
            big_switch1_sync <= {big_switch1_sync[0], big_switch[1]};
        end
    end

    // --- Mode MUX: select control source ---
    assign cpu_halt      = local_mode ? runner_cpu_halt      : uart_cpu_halt;
    assign cpu_step      = local_mode ? runner_cpu_step      : uart_cpu_step;
    assign cpu_reset     = local_mode ? runner_cpu_reset     : uart_cpu_reset;
    assign dbg_reg_addr  = local_mode ? runner_dbg_reg_addr  : uart_dbg_reg_addr;
    assign dmem_dbg_en   = local_mode ? runner_dmem_dbg_en   : uart_dmem_dbg_en;
    assign dmem_wr_en    = local_mode ? runner_dmem_wr_en    : uart_dmem_wr_en;
    assign dmem_dbg_addr = local_mode ? runner_dmem_dbg_addr : uart_dmem_dbg_addr;
    assign dmem_wr_data  = local_mode ? runner_dmem_wr_data  : uart_dmem_wr_data;

    // --- CPU select MUX: choose which CPU's outputs are visible ---
    assign dbg_reg_data = cpu_sel ? pipe_dbg_reg_data : single_dbg_reg_data;
    assign inst_rd_data = cpu_sel ? pipe_inst_rd_data : single_inst_rd_data;
    assign dmem_rd_data = cpu_sel ? pipe_dmem_rd_data : single_dmem_rd_data;
    assign dbg_pc       = cpu_sel ? pipe_dbg_pc       : single_dbg_pc;
    assign rst_led_debug = cpu_sel ? pipe_rst_led     : single_rst_led;
    assign imem_dbg_led  = cpu_sel ? pipe_imem_led    : single_imem_led;

    // --- Cycle count MUX ---
    wire [31:0] cycle_count = cpu_sel ? pipe_cycle_count : single_cycle_count;

    // --- Per-CPU run/debug gating: only selected CPU runs ---
    wire single_cpu_halt  = cpu_sel ? 1'b1 : cpu_halt;
    wire single_cpu_step  = cpu_sel ? 1'b0 : cpu_step;
    wire single_cpu_reset = cpu_sel ? 1'b1 : cpu_reset;
    wire pipe_cpu_halt    = cpu_sel ? cpu_halt : 1'b1;
    wire pipe_cpu_step    = cpu_sel ? cpu_step : 1'b0;
    wire pipe_cpu_reset   = cpu_sel ? cpu_reset : 1'b1;

    wire single_inst_dbg_en   = (~cpu_sel) & inst_dbg_en;
    wire single_inst_wr_en    = (~cpu_sel) & inst_wr_en;
    wire single_dmem_dbg_en   = (~cpu_sel) & dmem_dbg_en;
    wire single_dmem_wr_en    = (~cpu_sel) & dmem_wr_en;
    wire pipe_inst_dbg_en     = cpu_sel & inst_dbg_en;
    wire pipe_inst_wr_en      = cpu_sel & inst_wr_en;
    wire pipe_dmem_dbg_en     = cpu_sel & dmem_dbg_en;
    wire pipe_dmem_wr_en      = cpu_sel & dmem_wr_en;



    // 3. Keyboard and display text buffer
    wire [7:0] scan_code;
    wire       scan_ready;
    wire [7:0] ascii_char;
    wire       ascii_valid;
    wire [7:0] result_ascii;
    wire       result_valid;
    wire       result_busy;
    wire       display_valid = result_valid ? 1'b1 : ascii_valid;
    wire [7:0] display_char = result_valid ? result_ascii : ascii_char;

    (* ram_style = "block" *) reg [7:0] vga_chars [0:VGA_LENGTH-1];
    reg [6:0] line_len [0:TEXT_ROWS-1];
    (* ram_style = "distributed" *) reg [7:0] input_line_chars [0:TEXT_COLS-1];
    reg [6:0] input_line_len;
    reg [6:0] parse_line_len;
    reg       parse_start_pending;

    function [11:0] row_base;
        input [4:0] row;
        begin
            row_base = {1'b0, row, 6'b0} + {3'b000, row, 4'b0};
        end
    endfunction

    function [7:0] uart_mode_char;
        input [6:0] col;
        begin
            case (col)
                7'd0: uart_mode_char = "U";
                7'd1: uart_mode_char = "A";
                7'd2: uart_mode_char = "R";
                7'd3: uart_mode_char = "T";
                7'd4: uart_mode_char = " ";
                7'd5: uart_mode_char = "M";
                7'd6: uart_mode_char = "O";
                7'd7: uart_mode_char = "D";
                7'd8: uart_mode_char = "E";
                default: uart_mode_char = " ";
            endcase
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
        end else if (local_mode && display_valid) begin
            if (display_char == 8'h08) begin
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
            end else if (display_char == 8'h0A) begin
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
                vga_chars[write_addr] <= display_char;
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

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            input_line_len <= 7'd0;
            parse_line_len <= 7'd0;
            parse_start_pending <= 1'b0;
        end else begin
            parse_start_pending <= 1'b0;
            if (local_mode && ascii_valid) begin
                if (ascii_char == 8'h08) begin
                    if (input_line_len != 7'd0)
                        input_line_len <= input_line_len - 7'd1;
                end else if (ascii_char == 8'h0A) begin
                    parse_line_len <= input_line_len;
                    input_line_len <= 7'd0;
                    parse_start_pending <= 1'b1;
                end else if (input_line_len < TEXT_COLS) begin
                    input_line_chars[input_line_len] <= ascii_char;
                    input_line_len <= input_line_len + 7'd1;
                end
            end
        end
    end

    // 4. Parse current hex line on Enter, then run CPU locally
    wire [6:0] parser_col;
    wire [7:0] parser_ascii = input_line_chars[parser_col];
    wire parser_busy;
    wire parser_done;
    wire parser_ok;
    wire [31:0] num_n;
    wire [31:0] num_a;
    wire [31:0] num_b;
    wire runner_busy;
    wire runner_done_pulse;
    wire [31:0] runner_result;
    reg  [31:0] enter_cycle_count;
    wire [31:0] result_cycle_delta = cycle_count - enter_cycle_count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            enter_cycle_count <= 32'd0;
        end else if (local_mode && ascii_valid && (ascii_char == 8'h0A)) begin
            enter_cycle_count <= cycle_count;
        end
    end

    line_hex_parser u_line_hex_parser (
        .clk        (clk),
        .rst_n      (rst_n),
        .start      (parse_start_pending && !parser_busy && !runner_busy),
        .line_len   (parse_line_len),
        .char_col   (parser_col),
        .char_ascii (parser_ascii),
        .busy       (parser_busy),
        .done       (parser_done),
        .parse_ok   (parser_ok),
        .num_n      (num_n),
        .num_a      (num_a),
        .num_b      (num_b)
    );

    local_diff_runner u_local_diff_runner (
        .clk            (clk),
        .rst_n          (rst_n),
        .start          (local_mode && parser_done && parser_ok && !runner_busy),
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

    hex_serializer u_hex_serializer (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (runner_done_pulse),
        .value       (runner_result),
        .cycle_delta (result_cycle_delta),
        .ascii       (result_ascii),
        .valid       (result_valid),
        .busy        (result_busy)
    );

    // 5. Keyboard input debug
    assign small_led[7:0] = scan_code;

    // 6. UART debug module: keep UART instruction-memory programming path only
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

    // 7a. CPU Top - Single-Cycle (Runs at CPU Clock)
    cpu_top u_cpu_single (
        .clk           (cpu_clk),
        .rst_n         (rst_n),

        .cpu_halt      (single_cpu_halt),
        .cpu_step      (single_cpu_step),
        .cpu_reset     (single_cpu_reset),

        .dbg_reg_addr  (dbg_reg_addr),
        .dbg_reg_data  (single_dbg_reg_data),

        .inst_dbg_en   (single_inst_dbg_en),
        .inst_wr_en    (single_inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (single_inst_rd_data),

        .dmem_dbg_en   (single_dmem_dbg_en),
        .dmem_wr_en    (single_dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (single_dmem_rd_data),

        .dbg_pc        (single_dbg_pc),
        .cycle_count   (single_cycle_count),
        .rst_led_debug (single_rst_led),
        .imem_dbg_led  (single_imem_led)
    );

    // 7b. CPU Top - Pipeline (Runs at CPU Clock)
    cpu_top_pipeline u_cpu_pipe (
        .clk           (cpu_clk),
        .rst_n         (rst_n),

        .cpu_halt      (pipe_cpu_halt),
        .cpu_step      (pipe_cpu_step),
        .cpu_reset     (pipe_cpu_reset),

        .dbg_reg_addr  (dbg_reg_addr),
        .dbg_reg_data  (pipe_dbg_reg_data),

        .inst_dbg_en   (pipe_inst_dbg_en),
        .inst_wr_en    (pipe_inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (pipe_inst_rd_data),

        .dmem_dbg_en   (pipe_dmem_dbg_en),
        .dmem_wr_en    (pipe_dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (pipe_dmem_rd_data),

        .dbg_pc        (pipe_dbg_pc),
        .cycle_count   (pipe_cycle_count),
        .rst_led_debug (pipe_rst_led),
        .imem_dbg_led  (pipe_imem_led)
    );

    assign big_led[0] = rst_led_debug;
    assign big_led[1] = runner_busy;
    assign big_led[2] = parser_busy;
    assign big_led[3] = local_mode;
    assign big_led[4] = parser_done;
    assign big_led[5] = parser_ok;
    assign big_led[6] = runner_done_pulse;
    assign big_led[7] = cpu_sel;           // Show which CPU is active

    // 8. VGA Controller (100MHz clock, internal 25MHz pixel enable)
    wire [6:0] vga_char_col;
    wire [4:0] vga_char_row;
    wire [11:0] vga_char_index;
    wire [5:0] read_row_sum = top_row + vga_char_row;
    wire [4:0] read_phys_row = (read_row_sum >= TEXT_ROWS) ?
                               (read_row_sum - TEXT_ROWS) :
                               read_row_sum[4:0];
    wire [11:0] read_addr = row_base(read_phys_row) + vga_char_col;
    reg [11:0] vga_read_addr;
    reg [6:0]  vga_read_col;
    reg [4:0]  vga_read_row;
    reg [4:0]  vga_read_phys_row;
    reg [7:0]  vga_char_ascii;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vga_read_addr <= 12'd0;
            vga_read_col <= 7'd0;
            vga_read_row <= 5'd0;
            vga_read_phys_row <= 5'd0;
            vga_char_ascii <= 8'h20;
        end else begin
            vga_read_addr <= read_addr;
            vga_read_col <= vga_char_col;
            vga_read_row <= vga_char_row;
            vga_read_phys_row <= read_phys_row;
            if (!local_mode)
                vga_char_ascii <= (vga_read_row == 5'd0) ? uart_mode_char(vga_read_col) : 8'h20;
            else
                vga_char_ascii <= (vga_read_col < line_len[vga_read_phys_row]) ? vga_chars[vga_read_addr] : 8'h20;
        end
    end

    vga_640x480 #(
        .MAX_LENGTH(VGA_LENGTH)
    ) u_vga (
        .vga_clk         (clk),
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

    // 9. Keyboard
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
