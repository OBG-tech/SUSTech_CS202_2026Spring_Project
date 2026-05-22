`timescale 1ns / 1ps

module CPU_lui_tb;

    // Clock and control signals (driven like TopDebug would)
    reg clk;
    reg rst_n;
    reg cpu_halt;
    reg cpu_reset;
    reg cpu_step;

    // Debug / IMEM ports
    reg [4:0]  dbg_reg_addr;
    wire [31:0] dbg_reg_data;

    reg        inst_dbg_en;
    reg        inst_wr_en;
    reg [31:0] inst_dbg_addr;
    reg [31:0] inst_wr_data;
    wire [31:0] inst_rd_data;

    // DMem debug (unused here)
    reg        dmem_dbg_en;
    reg        dmem_wr_en;
    reg [31:0] dmem_dbg_addr;
    reg [31:0] dmem_wr_data;
    wire [31:0] dmem_rd_data;

    // status outputs
    wire [31:0] dbg_pc;
    wire rst_led_debug;
    wire imem_dbg_led;

    // Instantiate DUT
    cpu_top_pipeline dut (
        .clk(clk),
        .rst_n(rst_n),
        .cpu_halt(cpu_halt),
        .cpu_reset(cpu_reset),
        .cpu_step(cpu_step),
        .dbg_reg_addr(dbg_reg_addr),
        .dbg_reg_data(dbg_reg_data),
        .inst_dbg_en(inst_dbg_en),
        .inst_wr_en(inst_wr_en),
        .inst_dbg_addr(inst_dbg_addr),
        .inst_wr_data(inst_wr_data),
        .inst_rd_data(inst_rd_data),
        .dmem_dbg_en(dmem_dbg_en),
        .dmem_wr_en(dmem_wr_en),
        .dmem_dbg_addr(dmem_dbg_addr),
        .dmem_wr_data(dmem_wr_data),
        .dmem_rd_data(dmem_rd_data),
        .dbg_pc(dbg_pc),
        .rst_led_debug(rst_led_debug),
        .imem_dbg_led(imem_dbg_led)
    );

    // Clock: 10ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test stimulus
    initial begin
        // init
        rst_n = 0;
        cpu_reset = 1;
        cpu_halt = 0;
        cpu_step = 0;

        dbg_reg_addr = 0;

        inst_dbg_en = 0; inst_wr_en = 0; inst_dbg_addr = 0; inst_wr_data = 0;
        dmem_dbg_en = 0; dmem_wr_en = 0; dmem_dbg_addr = 0; dmem_wr_data = 0;

        #20;
        rst_n = 1; // release global reset, keep cpu_reset asserted
        #10;

        $display("--- Writing instructions into IMEM via debug port ---");
        // activate debug write port
        @(posedge clk);
        inst_dbg_en = 1; inst_wr_en = 1;

        // PC=0x00: LUI x12, 0x12345 -> expected register x12 = 0x12345000
        inst_dbg_addr = 32'h00000000; inst_wr_data = 32'h12345637; @(posedge clk);

        // (Optionally write a NOP to follow)
        inst_dbg_addr = 32'h00000004; inst_wr_data = 32'h00000013; @(posedge clk);

        // finish write
        inst_wr_en = 0; // leave inst_dbg_en=1 so we can read back

        // Read back to verify IMEM content (synchronous read on posedge)
        inst_dbg_addr = 32'h00000000; @(posedge clk);
        $display("IMEM[0] readback = 0x%08X", inst_rd_data);

        inst_dbg_addr = 32'h00000004; @(posedge clk);
        $display("IMEM[4] readback = 0x%08X", inst_rd_data);

        // disable debug access so IFetch can run
        inst_dbg_en = 0;

        // Small delay
        #10;

        $display("--- Release CPU internal reset and start pipeline (cpu_step=1) ---");
        @(posedge clk);
        cpu_reset = 0; // release cpu internal reset

        // set cpu_step high and ensure a negedge occurs so synchronizer captures it
        cpu_step = 1;
        // wait one negedge so cpu_step_sync becomes 1
        @(negedge clk);

        // Let pipeline run several cycles for instruction to reach WB
        repeat (8) @(posedge clk);

        // Check register x12 (rd=12)
        dbg_reg_addr = 5'd12; // x12
        #5; // tiny hold
        $display("Register x12 = 0x%08X (expected 0x12345000)", dbg_reg_data);

        // Also check PC and leds
        $display("dbg_pc = 0x%08X, rst_led_debug=%b, imem_dbg_led=%b", dbg_pc, rst_led_debug, imem_dbg_led);

        #50;
        $display("Simulation finished.");
        $finish;
    end

endmodule
