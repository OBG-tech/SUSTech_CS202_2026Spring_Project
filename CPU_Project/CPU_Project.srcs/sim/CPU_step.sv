`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/05/14 17:31:04
// Design Name: 
// Module Name: cpu_debug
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
module cpu_step_tb;

    //===========================================
    // 时钟和复位
    //===========================================
    reg clk;
    reg rst_n;
    
    initial clk = 0;
    always #5 clk = ~clk;  // 100MHz, 周期10ns
    
    //===========================================
    // CPU 控制与 Debug 接口
    //===========================================
    reg         cpu_halt;  // 在你的新代码里其实没用到，但还是要连上
    reg         cpu_reset;
    reg         cpu_step;  // 核心控制信号：0=冻结，1=运行
    
    reg  [4:0]  dbg_reg_addr;
    wire [31:0] dbg_reg_data;
    
    reg         inst_dbg_en, inst_wr_en;
    reg  [31:0] inst_dbg_addr, inst_wr_data;
    wire [31:0] inst_rd_data;
    
    reg         dmem_dbg_en, dmem_wr_en;
    reg  [31:0] dmem_dbg_addr, dmem_wr_data;
    wire [31:0] dmem_rd_data;
    
    wire [31:0] dbg_pc;

    //===========================================
    // 实例化被测顶层
    //===========================================
    cpu_top uut (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_halt       (cpu_halt),
        .cpu_reset      (cpu_reset),
        .cpu_step       (cpu_step),
        
        .dbg_reg_addr   (dbg_reg_addr),
        .dbg_reg_data   (dbg_reg_data),
        
        .inst_dbg_en    (inst_dbg_en),    .inst_wr_en     (inst_wr_en),
        .inst_dbg_addr  (inst_dbg_addr),  .inst_wr_data   (inst_wr_data),
        .inst_rd_data   (inst_rd_data),
        
        .dmem_dbg_en    (dmem_dbg_en),    .dmem_wr_en     (dmem_wr_en),
        .dmem_dbg_addr  (dmem_dbg_addr),  .dmem_wr_data   (dmem_wr_data),
        .dmem_rd_data   (dmem_rd_data),
        
        .dbg_pc         (dbg_pc)
    );
    
    //===========================================
    // 任务：通过 Debug 端口写入指令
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
    // 主测试流程
    //===========================================
    initial begin
        // 1. 初始化
        rst_n         = 0; 
        cpu_halt      = 0; 
        cpu_reset     = 0;
        cpu_step      = 0; // 初始状态设为 0，冻结 CPU 准备烧录
        
        dbg_reg_addr  = 0;
        inst_dbg_en   = 0; inst_wr_en = 0; inst_dbg_addr = 0; inst_wr_data = 0;
        dmem_dbg_en   = 0; dmem_wr_en = 0; dmem_dbg_addr = 0; dmem_wr_data = 0;
        
        #25;
        rst_n = 1;         // 释放复位
        
        // 2. 烧录测试指令 (修复了之前两处机器码错误)
        $display("=> 正在冻结 CPU 并烧录指令...");
        load_inst(0,  32'h00A00093);  // addi x1, x0, 10
        load_inst(1,  32'h01400113);  // addi x2, x0, 20
        load_inst(2,  32'hFFF00193);  // addi x3, x0, -1
        load_inst(3,  32'h0FF1F213);  // andi x4, x3, 0xFF
        load_inst(4,  32'h12306293);  // ori  x5, x0, 0x123
        load_inst(5,  32'h00F1C313);  // xori x6, x3, 0x0F
        load_inst(6,  32'h0001A393);  // slti x7, x3, 0
        load_inst(7,  32'h0140B413);  // sltiu x8, x1, 20
        load_inst(8,  32'h00209493);  // slli x9, x1, 2
        load_inst(9,  32'h01C1D513);  // srli x10, x3, 28
        load_inst(10, 32'h41C1D593);  // srai x11, x3, 28
        
        load_inst(11, 32'h00208633);  // add  x12, x1, x2
        load_inst(12, 32'h401106B3);  // sub  x13, x2, x1
        load_inst(13, 32'h0041F733);  // and  x14, x3, x4
        load_inst(14, 32'h0020E7B3);  // or   x15, x1, x2
        load_inst(15, 32'h0020C833);  // xor  x16, x1, x2
        load_inst(16, 32'h001098B3);  // sll  x17, x1, x1  (已修复)
        load_inst(17, 32'h0011A933);  // slt  x18, x3, x1
        load_inst(18, 32'h0030B9B3);  // sltu x19, x1, x3
        
        load_inst(19, 32'h12345A37);  // lui  x20, 0x12345
        load_inst(20, 32'h00000A97);  // auipc x21, 0
        
        load_inst(21, 32'h00102023);  // sw x1, 0(x0)
        load_inst(22, 32'h00202223);  // sw x2, 4(x0)
        load_inst(23, 32'h00002B03);  // lw x22, 0(x0)
        load_inst(24, 32'h00402B83);  // lw x23, 4(x0)
        
        load_inst(25, 32'h00110463);  // beq  x22, x1, +8
        load_inst(26, 32'h06300C13);  // addi x24, x0, 99  
        load_inst(27, 32'h00100C13);  // addi x24, x0, 1
        
        load_inst(28, 32'h00209463);  // bne  x1, x2, +8
        load_inst(29, 32'h06300C93);  // addi x25, x0, 99  
        load_inst(30, 32'h00200C93);  // addi x25, x0, 2
        
        load_inst(31, 32'h0011C463);  // blt  x3, x1, +8
        load_inst(32, 32'h06300D13);  // addi x26, x0, 99  
        load_inst(33, 32'h00300D13);  // addi x26, x0, 3
        
        load_inst(34, 32'h0010D463);  // bge  x2, x1, +8
        load_inst(35, 32'h06300D93);  // addi x27, x0, 99  
        load_inst(36, 32'h00400D93);  // addi x27, x0, 4
        
        load_inst(37, 32'h00800E6F);  // jal  x28, +8 (已修复)
        load_inst(38, 32'h06300E93);  // addi x29, x0, 99  
        load_inst(39, 32'h00500E93);  // addi x29, x0, 5
        
        load_inst(40, 32'h02A00F93);  // addi x31, x0, 42
        load_inst(41, 32'h0000006F);  // jal x0, 0
        
        // 3. 测试单步执行 (Single Step Testing)
        $display("=> 开始单步测试...");
        
        // 第 1 步
        @(negedge clk); cpu_step = 1; // 开启使能
        @(negedge clk); cpu_step = 0; // 维持 1 个周期后立刻关闭
        #30; // 停顿 3 个周期观察，PC 应该停在 0x4，且不再增加
        
        // 第 2 步
        @(negedge clk); cpu_step = 1; 
        @(negedge clk); cpu_step = 0; 
        #30; // PC 应该停在 0x8
        
        // 第 3 步
        @(negedge clk); cpu_step = 1; 
        @(negedge clk); cpu_step = 0; 
        #30; // PC 应该停在 0xC
        
        // 4. 连续执行跑完剩下的程序
        $display("=> 切换为连续运行模式，跑完剩余指令...");
        @(negedge clk); cpu_step = 1; // 永久拉高使能
        
        #2000; // 等待程序执行完毕
        
        // 5. 检查结果
        $display("========================================");
        $display("  SIMULATION COMPLETE - REGISTER DUMP");
        $display("========================================");
        check_results();
        $finish;
    end
    
    //===========================================
    // 波形监控 (观测 PC 停顿)
    //===========================================
//    always @(posedge clk) begin
//        if (rst_n) begin
//            $display("T=%0t | STEP=%b | PC=0x%08H | Inst=0x%08H", 
//                     $time, cpu_step, dbg_pc, uut.instruction);
//        end
//    end

    //===========================================
    // 自动检查任务 (保持不变)
    //===========================================
    task check_results;
        integer pass_count;
        integer fail_count;
        begin
            pass_count = 0;
            fail_count = 0;
            
            check_reg(1,  32'd10,       "addi x1, x0, 10",    pass_count, fail_count);
            check_reg(2,  32'd20,       "addi x2, x0, 20",    pass_count, fail_count);
            check_reg(3,  32'hFFFFFFFF, "addi x3, x0, -1",    pass_count, fail_count);
            check_reg(4,  32'd255,      "andi x4, x3, 0xFF",  pass_count, fail_count);
            check_reg(5,  32'h123,      "ori  x5, x0, 0x123", pass_count, fail_count);
            check_reg(6,  32'hFFFFFFF0, "xori x6, x3, 0x0F",  pass_count, fail_count);
            check_reg(7,  32'd1,        "slti x7, x3, 0",     pass_count, fail_count);
            check_reg(8,  32'd1,        "sltiu x8, x1, 20",   pass_count, fail_count);
            check_reg(9,  32'd40,       "slli x9, x1, 2",     pass_count, fail_count);
            check_reg(10, 32'hF,        "srli x10, x3, 28",   pass_count, fail_count);
            check_reg(11, 32'hFFFFFFFF, "srai x11, x3, 28",   pass_count, fail_count);
            
            check_reg(12, 32'd30,       "add  x12, x1, x2",   pass_count, fail_count);
            check_reg(13, 32'd10,       "sub  x13, x2, x1",   pass_count, fail_count);
            check_reg(14, 32'd255,      "and  x14, x3, x4",   pass_count, fail_count);
            check_reg(15, 32'd30,       "or   x15, x1, x2",   pass_count, fail_count);
            check_reg(16, 32'd30,       "xor  x16, x1, x2",   pass_count, fail_count);
            check_reg(17, 32'd10240,    "sll  x17, x1, x1",   pass_count, fail_count);
            check_reg(18, 32'd1,        "slt  x18, x3, x1",   pass_count, fail_count);
            check_reg(19, 32'd1,        "sltu x19, x1, x3",   pass_count, fail_count);
            
            check_reg(20, 32'h12345000, "lui x20, 0x12345",   pass_count, fail_count);
            check_reg(21, 32'h00000050, "auipc x21, 0",       pass_count, fail_count);
            
            check_reg(22, 32'd10,       "lw x22, 0(x0)",      pass_count, fail_count);
            check_reg(23, 32'd20,       "lw x23, 4(x0)",      pass_count, fail_count);
            
            check_reg(24, 32'd1,        "beq branch taken",   pass_count, fail_count);
            check_reg(25, 32'd2,        "bne branch taken",   pass_count, fail_count);
            check_reg(26, 32'd3,        "blt branch taken",   pass_count, fail_count);
            check_reg(27, 32'd4,        "bge branch taken",   pass_count, fail_count);
            
            check_reg(29, 32'd5,        "jal jump correct",   pass_count, fail_count);
            check_reg(31, 32'd42,       "program completed",  pass_count, fail_count);
            
            $display("----------------------------------------");
            $display("  PASSED: %0d / %0d", pass_count, pass_count + fail_count);
            $display("  FAILED: %0d / %0d", fail_count, pass_count + fail_count);
            $display("========================================");
        end
    endtask
    
    task check_reg;
        input [4:0]   reg_num;
        input [31:0]  expected;
        input [255:0] test_name;  
        inout integer pass_count;
        inout integer fail_count;
        reg   [31:0]  actual;
        begin
            dbg_reg_addr = reg_num;
            #1; 
            actual = dbg_reg_data;
            if (actual === expected) begin
                $display("[PASS] x%0d = 0x%08H  (%0s)", reg_num, actual, test_name);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] x%0d = 0x%08H, expected 0x%08H  (%0s)", reg_num, actual, expected, test_name);
                fail_count = fail_count + 1;
            end
        end
    endtask

endmodule