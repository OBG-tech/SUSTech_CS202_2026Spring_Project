`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Performance Comparison Testbench
// Runs the same loop program on both cpu_top (single-cycle) and
// cpu_top_pipeline, counts cycles to completion, and reports speedup.
//////////////////////////////////////////////////////////////////////////////////
module CPU_perf_compare_tb;

    //===========================================
    // Clock and Reset
    //===========================================
    reg clk;
    reg rst_n;

    initial clk = 0;
    always #5 clk = ~clk;  // 100MHz, 10ns period

    //===========================================
    // Shared control signals
    //===========================================
    reg         cpu_halt;
    reg         cpu_reset;
    reg         cpu_step;

    reg  [4:0]  dbg_reg_addr;

    reg         inst_dbg_en, inst_wr_en;
    reg  [31:0] inst_dbg_addr, inst_wr_data;

    reg         dmem_dbg_en, dmem_wr_en;
    reg  [31:0] dmem_dbg_addr, dmem_wr_data;

    //===========================================
    // Single-cycle CPU signals
    //===========================================
    wire [31:0] s_dbg_reg_data;
    wire [31:0] s_inst_rd_data;
    wire [31:0] s_dmem_rd_data;
    wire [31:0] s_dbg_pc;

    //===========================================
    // Pipeline CPU signals
    //===========================================
    wire [31:0] p_dbg_reg_data;
    wire [31:0] p_inst_rd_data;
    wire [31:0] p_dmem_rd_data;
    wire [31:0] p_dbg_pc;

    //===========================================
    // Instantiate Single-Cycle CPU
    //===========================================
    cpu_top u_single (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_halt       (cpu_halt),
        .cpu_reset      (cpu_reset),
        .cpu_step       (cpu_step),

        .dbg_reg_addr   (dbg_reg_addr),
        .dbg_reg_data   (s_dbg_reg_data),

        .inst_dbg_en    (inst_dbg_en),
        .inst_wr_en     (inst_wr_en),
        .inst_dbg_addr  (inst_dbg_addr),
        .inst_wr_data   (inst_wr_data),
        .inst_rd_data   (s_inst_rd_data),

        .dmem_dbg_en    (dmem_dbg_en),
        .dmem_wr_en     (dmem_wr_en),
        .dmem_dbg_addr  (dmem_dbg_addr),
        .dmem_wr_data   (dmem_wr_data),
        .dmem_rd_data   (s_dmem_rd_data),

        .dbg_pc         (s_dbg_pc)
    );

    //===========================================
    // Instantiate Pipeline CPU
    //===========================================
    cpu_top_pipeline u_pipe (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_halt       (cpu_halt),
        .cpu_reset      (cpu_reset),
        .cpu_step       (cpu_step),

        .dbg_reg_addr   (dbg_reg_addr),
        .dbg_reg_data   (p_dbg_reg_data),

        .inst_dbg_en    (inst_dbg_en),
        .inst_wr_en     (inst_wr_en),
        .inst_dbg_addr  (inst_dbg_addr),
        .inst_wr_data   (inst_wr_data),
        .inst_rd_data   (p_inst_rd_data),

        .dmem_dbg_en    (dmem_dbg_en),
        .dmem_wr_en     (dmem_wr_en),
        .dmem_dbg_addr  (dmem_dbg_addr),
        .dmem_wr_data   (dmem_wr_data),
        .dmem_rd_data   (p_dmem_rd_data),

        .dbg_pc         (p_dbg_pc)
    );

    //===========================================
    // Cycle counters
    //===========================================
    integer single_cycles;
    integer pipe_cycles;
    reg     single_done;
    reg     pipe_done;

    // Done PC: the "jal x0, 0" infinite loop address
    // Program: 7 instructions => done at PC = 6*4 = 0x18
    localparam [31:0] DONE_PC = 32'h0000_0018;

    always @(posedge clk) begin
        if (rst_n && cpu_step && !single_done) begin
            single_cycles <= single_cycles + 1;
            if (s_dbg_pc == DONE_PC)
                single_done <= 1'b1;
        end
        if (rst_n && cpu_step && !pipe_done) begin
            pipe_cycles <= pipe_cycles + 1;
            if (p_dbg_pc == DONE_PC)
                pipe_done <= 1'b1;
        end
    end

    //===========================================
    // Task: load instruction into both CPUs
    //===========================================
    task load_inst;
        input [31:0] idx;
        input [31:0] data;
        begin
            @(negedge clk);
            inst_dbg_en   = 1;
            inst_wr_en    = 1;
            inst_dbg_addr = idx * 4;
            inst_wr_data  = data;
            @(negedge clk);
            inst_dbg_en   = 0;
            inst_wr_en    = 0;
        end
    endtask

    //===========================================
    // Task: check register value
    //===========================================
    task check_reg_single;
        input [4:0]   reg_num;
        input [31:0]  expected;
        input [255:0] name;
        begin
            dbg_reg_addr = reg_num;
            #1;
            if (s_dbg_reg_data === expected)
                $display("[SINGLE PASS] x%0d = 0x%08H  (%0s)", reg_num, s_dbg_reg_data, name);
            else
                $display("[SINGLE FAIL] x%0d = 0x%08H, expected 0x%08H  (%0s)", reg_num, s_dbg_reg_data, expected, name);
        end
    endtask

    task check_reg_pipe;
        input [4:0]   reg_num;
        input [31:0]  expected;
        input [255:0] name;
        begin
            dbg_reg_addr = reg_num;
            #1;
            if (p_dbg_reg_data === expected)
                $display("[PIPE   PASS] x%0d = 0x%08H  (%0s)", reg_num, p_dbg_reg_data, name);
            else
                $display("[PIPE   FAIL] x%0d = 0x%08H, expected 0x%08H  (%0s)", reg_num, p_dbg_reg_data, expected, name);
        end
    endtask

    //===========================================
    // Main test flow
    //===========================================
    initial begin
        // 1. Initialize
        rst_n         = 0;
        cpu_halt      = 0;
        cpu_reset     = 0;
        cpu_step      = 0;
        dbg_reg_addr  = 0;
        inst_dbg_en   = 0; inst_wr_en = 0; inst_dbg_addr = 0; inst_wr_data = 0;
        dmem_dbg_en   = 0; dmem_wr_en = 0; dmem_dbg_addr = 0; dmem_wr_data = 0;
        single_cycles = 0;
        pipe_cycles   = 0;
        single_done   = 0;
        pipe_done     = 0;

        #25;
        rst_n = 1;

        // 2. Load loop program (sum = 1 + 2 + ... + 10 = 55)
        // --------------------------------------------------
        // Idx  PC    Instruction          Assembly
        //  0   0x00  addi x1, x0, 11      # bound = N+1 (for blt)
        //  1   0x04  addi x2, x0, 0       # sum = 0
        //  2   0x08  addi x3, x0, 1       # i = 1
        //  3   0x0C  add  x2, x2, x3      # loop: sum += i
        //  4   0x10  addi x3, x3, 1       # i++
        //  5   0x14  blt  x3, x1, -8      # if i < 11 goto loop (PC 0x0C)
        //  6   0x18  jal  x0, 0           # done: infinite loop
        // --------------------------------------------------
        $display("=> Loading loop program (sum 1..10)...");

        load_inst(0, 32'h00B00093);  // addi x1, x0, 11
        load_inst(1, 32'h00000113);  // addi x2, x0, 0
        load_inst(2, 32'h00100193);  // addi x3, x0, 1
        load_inst(3, 32'h00310133);  // add  x2, x2, x3
        load_inst(4, 32'h00118193);  // addi x3, x3, 1
        load_inst(5, 32'hFE11CCE3);  // blt  x3, x1, -8 (back to PC 0x0C)
        load_inst(6, 32'h0000006F);  // jal x0, 0 (infinite loop = done)

        // 3. Run both CPUs
        $display("=> Starting both CPUs...");
        @(negedge clk); cpu_step = 1;

        // 4. Wait for both to finish
        wait(single_done && pipe_done);
        #100;
        cpu_step = 0;
        #20;

        // 5. Verify results
        $display("");
        $display("========================================");
        $display("   PERFORMANCE COMPARISON RESULTS");
        $display("========================================");
        $display("");

        // Check sum = 55 (1+2+...+10)
        check_reg_single(2, 32'd55, "sum = 1+2+...+10");
        check_reg_pipe  (2, 32'd55, "sum = 1+2+...+10");
        $display("");

        // Check i = 11 (loop exit value)
        check_reg_single(3, 32'd11, "i final value");
        check_reg_pipe  (3, 32'd11, "i final value");
        $display("");

        $display("----------------------------------------");
        $display("  [Single-Cycle] Cycles to done: %0d", single_cycles);
        $display("  [Pipeline]     Cycles to done: %0d", pipe_cycles);
        $display("----------------------------------------");
        if (pipe_cycles > 0) begin
            $display("  Speedup: %0d / %0d = %.2fx",
                     single_cycles, pipe_cycles,
                     (1.0 * single_cycles) / (1.0 * pipe_cycles));
        end
        $display("========================================");
        $display("");

        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $display("[TIMEOUT] Simulation exceeded 100us!");
        $display("  single_done=%b  pipe_done=%b", single_done, pipe_done);
        $display("  single_pc=0x%08H  pipe_pc=0x%08H", s_dbg_pc, p_dbg_pc);
        $display("  single_cycles=%0d  pipe_cycles=%0d", single_cycles, pipe_cycles);
        $finish;
    end

endmodule
