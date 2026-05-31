`timescale 1ns / 1ps

module CPU_mul_div_tb;
    reg clk;
    reg rst_n;
    reg cpu_halt;
    reg cpu_reset;
    reg cpu_step;
    reg [4:0] dbg_reg_addr;
    reg inst_dbg_en;
    reg inst_wr_en;
    reg [31:0] inst_dbg_addr;
    reg [31:0] inst_wr_data;
    reg dmem_dbg_en;
    reg dmem_wr_en;
    reg [31:0] dmem_dbg_addr;
    reg [31:0] dmem_wr_data;

    wire [31:0] single_dbg_reg_data;
    wire [31:0] single_inst_rd_data;
    wire [31:0] single_dmem_rd_data;
    wire [31:0] single_dbg_pc;
    wire [31:0] single_cycle_count;
    wire single_rst_led;
    wire single_imem_led;

    wire [31:0] pipe_dbg_reg_data;
    wire [31:0] pipe_inst_rd_data;
    wire [31:0] pipe_dmem_rd_data;
    wire [31:0] pipe_dbg_pc;
    wire [31:0] pipe_cycle_count;
    wire pipe_rst_led;
    wire pipe_imem_led;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    cpu_top u_single (
        .clk           (clk),
        .rst_n         (rst_n),
        .cpu_halt      (cpu_halt),
        .cpu_reset     (cpu_reset),
        .cpu_step      (cpu_step),
        .dbg_reg_addr  (dbg_reg_addr),
        .dbg_reg_data  (single_dbg_reg_data),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (single_inst_rd_data),
        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (single_dmem_rd_data),
        .dbg_pc        (single_dbg_pc),
        .cycle_count   (single_cycle_count),
        .rst_led_debug (single_rst_led),
        .imem_dbg_led  (single_imem_led)
    );

    cpu_top_pipeline u_pipe (
        .clk           (clk),
        .rst_n         (rst_n),
        .cpu_halt      (cpu_halt),
        .cpu_reset     (cpu_reset),
        .cpu_step      (cpu_step),
        .dbg_reg_addr  (dbg_reg_addr),
        .dbg_reg_data  (pipe_dbg_reg_data),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (pipe_inst_rd_data),
        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (pipe_dmem_rd_data),
        .dbg_pc        (pipe_dbg_pc),
        .cycle_count   (pipe_cycle_count),
        .rst_led_debug (pipe_rst_led),
        .imem_dbg_led  (pipe_imem_led)
    );

    function [31:0] r_inst;
        input [6:0] funct7;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        begin
            r_inst = {funct7, rs2, rs1, funct3, rd, 7'b0110011};
        end
    endfunction

    function [31:0] i_inst;
        input [11:0] imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        begin
            i_inst = {imm, rs1, funct3, rd, 7'b0010011};
        end
    endfunction

    function [31:0] u_lui;
        input [19:0] imm20;
        input [4:0] rd;
        begin
            u_lui = {imm20, rd, 7'b0110111};
        end
    endfunction

    task load_inst;
        input [31:0] idx;
        input [31:0] data;
        begin
            @(negedge clk);
            inst_dbg_en = 1'b1;
            inst_wr_en = 1'b1;
            inst_dbg_addr = idx << 2;
            inst_wr_data = data;
            @(negedge clk);
            inst_dbg_en = 1'b0;
            inst_wr_en = 1'b0;
        end
    endtask

    task check_reg;
        input [4:0] reg_num;
        input [31:0] expected;
        input [255:0] name;
        begin
            dbg_reg_addr = reg_num;
            #1;
            if (single_dbg_reg_data !== expected) begin
                $display("[SINGLE FAIL] x%0d = 0x%08H, expected 0x%08H (%0s)", reg_num, single_dbg_reg_data, expected, name);
                $fatal;
            end
            if (pipe_dbg_reg_data !== expected) begin
                $display("[PIPE FAIL] x%0d = 0x%08H, expected 0x%08H (%0s)", reg_num, pipe_dbg_reg_data, expected, name);
                $fatal;
            end
            $display("[PASS] x%0d = 0x%08H (%0s)", reg_num, expected, name);
        end
    endtask

    initial begin
        rst_n = 1'b0;
        cpu_halt = 1'b1;
        cpu_reset = 1'b0;
        cpu_step = 1'b0;
        dbg_reg_addr = 5'd0;
        inst_dbg_en = 1'b0;
        inst_wr_en = 1'b0;
        inst_dbg_addr = 32'd0;
        inst_wr_data = 32'd0;
        dmem_dbg_en = 1'b0;
        dmem_wr_en = 1'b0;
        dmem_dbg_addr = 32'd0;
        dmem_wr_data = 32'd0;

        #25;
        rst_n = 1'b1;

        load_inst(0,  i_inst(12'd6,  5'd0, 3'b000, 5'd1));      // addi x1, x0, 6
        load_inst(1,  i_inst(12'hFF9, 5'd0, 3'b000, 5'd2));     // addi x2, x0, -7
        load_inst(2,  r_inst(7'b0000001, 5'd2, 5'd1, 3'b000, 5'd3));  // mul x3, x1, x2
        load_inst(3,  i_inst(12'd5,  5'd3, 3'b000, 5'd4));      // addi x4, x3, 5
        load_inst(4,  i_inst(12'd100, 5'd0, 3'b000, 5'd5));     // addi x5, x0, 100
        load_inst(5,  i_inst(12'hFF9, 5'd0, 3'b000, 5'd6));     // addi x6, x0, -7
        load_inst(6,  r_inst(7'b0000001, 5'd6, 5'd5, 3'b100, 5'd7));  // div x7, x5, x6
        load_inst(7,  i_inst(12'd1,  5'd7, 3'b000, 5'd8));      // addi x8, x7, 1
        load_inst(8,  i_inst(12'hF9C, 5'd0, 3'b000, 5'd9));     // addi x9, x0, -100
        load_inst(9,  r_inst(7'b0000001, 5'd6, 5'd9, 3'b100, 5'd10)); // div x10, x9, x6
        load_inst(10, r_inst(7'b0000001, 5'd0, 5'd5, 3'b100, 5'd11)); // div x11, x5, x0
        load_inst(11, u_lui(20'h80000, 5'd12));                 // lui x12, 0x80000
        load_inst(12, i_inst(12'hFFF, 5'd0, 3'b000, 5'd13));    // addi x13, x0, -1
        load_inst(13, r_inst(7'b0000001, 5'd13, 5'd12, 3'b100, 5'd14)); // div x14, x12, x13
        load_inst(14, 32'h0000006F);                            // jal x0, 0

        @(negedge clk);
        cpu_reset = 1'b1;
        @(negedge clk);
        cpu_reset = 1'b0;
        cpu_halt = 1'b0;
        cpu_step = 1'b1;

        repeat (320) @(posedge clk);
        cpu_step = 1'b0;
        cpu_halt = 1'b1;
        #20;

        check_reg(3,  32'hFFFF_FFD6, "mul 6 * -7");
        check_reg(4,  32'hFFFF_FFDB, "mul dependency addi");
        check_reg(7,  32'hFFFF_FFF2, "div 100 / -7");
        check_reg(8,  32'hFFFF_FFF3, "div dependency addi");
        check_reg(10, 32'h0000_000E, "div -100 / -7");
        check_reg(11, 32'hFFFF_FFFF, "div by zero");
        check_reg(14, 32'h8000_0000, "div overflow");

        $display("MUL/DIV directed test passed.");
        $finish;
    end
endmodule
