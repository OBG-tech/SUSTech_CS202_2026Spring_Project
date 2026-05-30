`timescale 1ns / 1ps

module CPU_jal_jalr_tb;

    reg clk;
    reg rst_n;
    
    // Controls
    reg cpu_halt;
    reg cpu_reset;
    reg cpu_step;
    
    // Single cycle signals
    reg  [4:0]  dbg_reg_addr_single;
    wire [31:0] dbg_reg_data_single;
    reg         inst_dbg_en_single, inst_wr_en_single;
    reg  [31:0] inst_dbg_addr_single, inst_wr_data_single;
    wire [31:0] inst_rd_data_single;
    wire [31:0] dbg_pc_single;
    
    // Pipeline signals
    reg  [4:0]  dbg_reg_addr_pipe;
    wire [31:0] dbg_reg_data_pipe;
    reg         inst_dbg_en_pipe, inst_wr_en_pipe;
    reg  [31:0] inst_dbg_addr_pipe, inst_wr_data_pipe;
    wire [31:0] inst_rd_data_pipe;
    wire [31:0] dbg_pc_pipe;
    
    // Instantiate Single Cycle CPU
    cpu_top uut_single (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_halt       (cpu_halt),
        .cpu_reset      (cpu_reset),
        .cpu_step       (cpu_step),
        .dbg_reg_addr   (dbg_reg_addr_single),
        .dbg_reg_data   (dbg_reg_data_single),
        .inst_dbg_en    (inst_dbg_en_single),
        .inst_wr_en     (inst_wr_en_single),
        .inst_dbg_addr  (inst_dbg_addr_single),
        .inst_wr_data   (inst_wr_data_single),
        .inst_rd_data   (inst_rd_data_single),
        .dmem_dbg_en    (1'b0),
        .dmem_wr_en     (1'b0),
        .dmem_dbg_addr  (32'h0),
        .dmem_wr_data   (32'h0),
        .dbg_pc         (dbg_pc_single)
    );

    // Instantiate Pipeline CPU
    cpu_top_pipeline uut_pipe (
        .clk            (clk),
        .rst_n          (rst_n),
        .cpu_halt       (cpu_halt),
        .cpu_reset      (cpu_reset),
        .cpu_step       (cpu_step),
        .dbg_reg_addr   (dbg_reg_addr_pipe),
        .dbg_reg_data   (dbg_reg_data_pipe),
        .inst_dbg_en    (inst_dbg_en_pipe),
        .inst_wr_en     (inst_wr_en_pipe),
        .inst_dbg_addr  (inst_dbg_addr_pipe),
        .inst_wr_data   (inst_wr_data_pipe),
        .inst_rd_data   (inst_rd_data_pipe),
        .dmem_dbg_en    (1'b0),
        .dmem_wr_en     (1'b0),
        .dmem_dbg_addr  (32'h0),
        .dmem_wr_data   (32'h0),
        .dbg_pc         (dbg_pc_pipe)
    );

    // Clock: 10ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Helper task to load instructions into both memories
    task load_inst;
        input [31:0] idx;
        input [31:0] data;
        begin
            @(negedge clk);
            inst_dbg_en_single   = 1;
            inst_wr_en_single    = 1;
            inst_dbg_addr_single = idx * 4;
            inst_wr_data_single  = data;
            
            inst_dbg_en_pipe     = 1;
            inst_wr_en_pipe      = 1;
            inst_dbg_addr_pipe   = idx * 4;
            inst_wr_data_pipe    = data;
            @(negedge clk);
            inst_dbg_en_single   = 0;
            inst_wr_en_single    = 0;
            inst_dbg_en_pipe     = 0;
            inst_wr_en_pipe      = 0;
        end
    endtask

    integer i;

    initial begin
        // 1. Initialize control signals
        rst_n     = 0;
        cpu_halt  = 0;
        cpu_reset = 1;
        cpu_step  = 0;
        
        dbg_reg_addr_single = 0;
        dbg_reg_addr_pipe   = 0;
        
        inst_dbg_en_single = 0; inst_wr_en_single = 0; inst_dbg_addr_single = 0; inst_wr_data_single = 0;
        inst_dbg_en_pipe   = 0; inst_wr_en_pipe   = 0; inst_dbg_addr_pipe   = 0; inst_wr_data_pipe   = 0;
        
        #25;
        rst_n = 1; // Release power-on reset
        #10;
        
        // 2. Load the test program
        $display("=================================================");
        $display("   Loading JAL + JALR Test Program to IMEM...   ");
        $display("=================================================");
        
        // Instructions:
        // PC=0x00: addi x6, x0, 5    (t1 = 5)
        load_inst(0, 32'h00500313);
        // PC=0x04: addi x7, x0, 6    (t2 = 6)
        load_inst(1, 32'h00600393);
        // PC=0x08: jal x1, 12        (jump to 0x14, ra/x1 = 0x0C)
        load_inst(2, 32'h00C000EF);
        // PC=0x0C: add x19, x6, x7   (s3/x19 = t1 + t2 = 11)
        load_inst(3, 32'h007309B3);
        // PC=0x10: jal x0, 0         (infinite loop at 0x10)
        load_inst(4, 32'h000000EF);
        // PC=0x14: jalr x0, 0(x1)    (jump to ra/x1, PC -> 0x0C)
        load_inst(5, 32'h00008067);
        
        #10;
        $display("Program loaded successfully.");
        
        // 3. Release internal CPU resets and start execution
        @(posedge clk);
        cpu_reset = 0;
        cpu_step  = 1; // Keep cpu_step high for continuous running
        
        $display("\n=================================================");
        $display("   Starting CPU execution tracking...            ");
        $display("=================================================");
        
        // Monitor outputs cycle by cycle
        // Let's run for 20 clock cycles
        for (i = 1; i <= 25; i = i + 1) begin
            @(posedge clk);
            #1; // Wait a moment for register values to settle
            
            // Read registers of interest for both CPUs
            // Read x6 (t1)
            dbg_reg_addr_single = 5'd6;
            dbg_reg_addr_pipe   = 5'd6;
            #0.1;
            $display("[Cycle %2d] -- Single-Cycle: PC=0x%08h, x6=0x%08h | Pipeline: PC=0x%08h, x6=0x%08h", 
                     i, dbg_pc_single, dbg_reg_data_single, dbg_pc_pipe, dbg_reg_data_pipe);
            
            // Read x7 (t2)
            dbg_reg_addr_single = 5'd7;
            dbg_reg_addr_pipe   = 5'd7;
            #0.1;
            $display("             Single-Cycle:            x7=0x%08h | Pipeline:            x7=0x%08h", 
                     dbg_reg_data_single, dbg_reg_data_pipe);
            
            // Read x1 (ra)
            dbg_reg_addr_single = 5'd1;
            dbg_reg_addr_pipe   = 5'd1;
            #0.1;
            $display("             Single-Cycle:            x1=0x%08h | Pipeline:            x1=0x%08h", 
                     dbg_reg_data_single, dbg_reg_data_pipe);
            
            // Read x19 (s3)
            dbg_reg_addr_single = 5'd19;
            dbg_reg_addr_pipe   = 5'd19;
            #0.1;
            $display("             Single-Cycle:           x19=0x%08h | Pipeline:           x19=0x%08h", 
                     dbg_reg_data_single, dbg_reg_data_pipe);
            $display("---------------------------------------------------------------------------------");
        end
        
        $display("Simulation complete.");
        $finish;
    end

endmodule
