`timescale 1ns / 1ps

module TopDebug_tb;
    reg clk;
    reg rst_n_bottom;
    reg uart_rx;
    reg ps2_clk;
    reg ps2_data;

    wire [3:0] vga_red;
    wire [3:0] vga_green;
    wire [3:0] vga_blue;
    wire vga_hsync;
    wire vga_vsync;
    wire uart_tx;

    TopDebug uut (
        .clk          (clk),
        .rst_n_bottom (rst_n_bottom),
        .uart_rx      (uart_rx),
        .ps2_clk      (ps2_clk),
        .ps2_data     (ps2_data),
        .vga_red      (vga_red),
        .vga_green    (vga_green),
        .vga_blue     (vga_blue),
        .vga_hsync    (vga_hsync),
        .vga_vsync    (vga_vsync),
        .uart_tx      (uart_tx)
    );

    initial begin
        clk = 0;
        rst_n_bottom = 0;
        uart_rx = 1;    
        ps2_clk = 1;    
        ps2_data = 1;

        #100;
        
        // --- 1. 模拟加载指令机器码 ---
        uut.u_cpu.u_ifetch.uimem.mem[0] = 32'h0001A503; // lw x10, 0(x3)
        uut.u_cpu.u_ifetch.uimem.mem[1] = 32'h0041a583; // lw x11, 4(x3)
        uut.u_cpu.u_ifetch.uimem.mem[2] = 32'h00b57633; // and x12, x10, x11
        // uut.u_cpu.u_ifetch.uimem.mem[2] = 32'h00baf633; // and x12, x21, x11 
        uut.u_cpu.u_ifetch.uimem.mem[3] = 32'h00c1a423; // sw x12, 8(x3)
        uut.u_cpu.u_ifetch.uimem.mem[4] = 32'h0000006f; // j end_case0

        // --- 2. 模拟硬连线设置 x3 (gp) = 0x4000 (建议匹配平台基地址) ---
        // 如果你的 DMem 内部没有对 0x4000 做偏移减法，则这里保持 32'h0 即可
        uut.u_cpu.u_register.registers[3] = 32'h00004000; 

        // --- 3. 注入测试用例输入数据 ---
        uut.u_cpu.u_data_memory.mem[0] = 32'h0000000B; // 对应 0(gp) 的数据
        uut.u_cpu.u_data_memory.mem[1] = 32'h00000001; // 对应 4(gp) 的数据

        #10;
        rst_n_bottom = 1; // 释放复位
        $display("[TopDebug_tb] Reset released, Instructions and Data injected.");

        // 运行 100 个周期确保跑完
        repeat (100) @(posedge clk);

        // ==========================================
        // 【修正点】将底下的 u_regfile 统统替换为了真实的 u_register
        // ==========================================
        $display("======= Simulation Complete =======");
        $display("Time: %0t", $time);
        $display("Input A (0(gp)): 0x%h", uut.u_cpu.u_data_memory.mem[0]);
        $display("Input B (4(gp)): 0x%h", uut.u_cpu.u_data_memory.mem[1]);
        $display("------------------------------------");
        $display("Reg x10 Value  : 0x%h", uut.u_cpu.u_register.registers[10]);
        $display("Reg x11 Value  : 0x%h", uut.u_cpu.u_register.registers[11]);
        $display("Reg x12 (Result): 0x%h", uut.u_cpu.u_register.registers[12]);
        $display("Mem 0x8 Value  : 0x%h", uut.u_cpu.u_data_memory.mem[2]);
        $display("====================================");

        // 自动断言检查
        if (uut.u_cpu.u_register.registers[12] == 32'h00000001) begin
            $display(">>> [SUCCESS] AND operation verified correctly! <<<");
        end else begin
            $display(">>> [FAILURE] Expected 0x1, but got 0x%h <<<", uut.u_cpu.u_register.registers[12]);
        end

        $finish;
    end

    always #5 clk = ~clk; // 100MHz clock

endmodule