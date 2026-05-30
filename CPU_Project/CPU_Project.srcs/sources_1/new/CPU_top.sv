module cpu_top(
    input wire clk,
    input wire rst_n,            // Active-low reset

    // Debug: CPU control
    input wire         cpu_halt,
    input wire         cpu_reset,
    input wire         cpu_step,

    // Debug: register read
    input wire  [4:0]  dbg_reg_addr,
    output wire [31:0] dbg_reg_data,

    // Debug: instruction memory
    input wire         inst_dbg_en,
    input wire         inst_wr_en,
    input wire  [31:0] inst_dbg_addr,
    input wire  [31:0] inst_wr_data,
    output wire [31:0] inst_rd_data,

    // Debug: data memory
    input wire         dmem_dbg_en,
    input wire         dmem_wr_en,
    input wire  [31:0] dmem_dbg_addr,
    input wire  [31:0] dmem_wr_data,
    output wire [31:0] dmem_rd_data,

    // Debug: PC
    output wire [31:0] dbg_pc,

    // Debug: cycle counter
    output wire [31:0] cycle_count,

    //debug led
    output reg rst_led_debug,
    output wire imem_dbg_led

);

    // ============================================================
    // Internal reset: combine hardware reset and debug soft reset
    // ============================================================
    wire internal_rst_n = rst_n & ~cpu_reset;

    // ============================================================
    // Instruction decode fields
    // ============================================================
    wire [31:0] instruction;
    wire [6:0]  opcode = instruction[6:0];
    wire [4:0]  rd     = instruction[11:7];
    wire [2:0]  funct3 = instruction[14:12];
    wire [4:0]  rs1    = instruction[19:15];
    wire [4:0]  rs2    = instruction[24:20];
    wire [6:0]  funct7 = instruction[31:25];

    // ============================================================
    // Control signals
    // ============================================================
    wire        RegWrite, ALUSrc, ALUSrc1;
    wire        MemWrite, MemRead;
    wire        Branch, Jump, JumpReg;
    wire [1:0]  ALUOp, WBSel;

    Controller u_control(
        .opcode   (opcode),
        .RegWrite (RegWrite),
        .ALUSrc   (ALUSrc),
        .ALUSrc1  (ALUSrc1),
        .MemWrite (MemWrite),
        .MemRead  (MemRead),
        .Branch   (Branch),
        .Jump     (Jump),
        .JumpReg  (JumpReg),
        .ALUOp    (ALUOp),
        .WBSel    (WBSel)
    );

    assign rst_led_debug = internal_rst_n; // Light up LED when in reset

    // ============================================================
    // Cycle counter: counts every cpu_step tick
    // ============================================================
    reg [31:0] cycle_cnt;
    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n)
            cycle_cnt <= 32'd0;
        else if (cpu_step_sync)
            cycle_cnt <= cycle_cnt + 32'd1;
    end
    assign cycle_count = cycle_cnt;

    // ============================================================
    // cpu_step synchronizer (CDC: 100MHz -> 25MHz cpu_clk)
    // 2-FF synchronizer prevents metastability
    // ============================================================
    reg cpu_step_sync;
    always @(negedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            cpu_step_sync <= 1'b0;
        end else begin
            cpu_step_sync <= cpu_step;
        end
    end

    wire is_mul_div;
    wire start_long_op;
    wire long_wait;
    wire long_complete;

    // ============================================================
    // Load pending: Synchronous BRAM read latency is 1 cycle.
    // Load instructions require 2 cycles to complete.
    // Cycle 1: ALU computes address and sends it to DataMem; freeze PC/write-back.
    // Cycle 2: mem_read_data is valid, write back to register.
    // ============================================================
    reg        load_pending;
    reg [4:0]  load_rd;
    reg        load_RegWrite;
    reg        long_active;

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            load_pending  <= 1'b0;
            load_rd       <= 5'b0;
            load_RegWrite <= 1'b0;
            long_active   <= 1'b0;
        end else if (cpu_step_sync && !alu_busy) begin
            if (!load_pending && MemRead) begin
                // Load Cycle 1: save write-back info, enter wait state
                load_pending  <= 1'b1;
                load_rd       <= rd;
                load_RegWrite <= RegWrite;
            end else begin
                // Load Cycle 2 or non-load instruction: clear pending
                load_pending  <= 1'b0;
            end

            if (start_long_op)
                long_active <= 1'b1;
            else if (long_active && !alu_busy)
                long_active <= 1'b0;
            else if (!is_mul_div)
                long_active <= 1'b0;
        end
    end

    // ============================================================
    // cpu_step gating: prevent state changes when CPU is frozen
    // During load_pending, normal write-backs and mem writes are also disabled
    // ============================================================
    // Load Cycle 2: write back using the saved load_RegWrite
    wire gated_RegWrite = load_pending ? (load_RegWrite & cpu_step_sync & ~alu_busy)
                                       : (RegWrite & cpu_step_sync & ~MemRead & (!is_mul_div || long_complete));
    wire gated_MemWrite = MemWrite & cpu_step_sync & ~load_pending & !long_wait;

    // ============================================================
    // Immediate generator
    // ============================================================
    wire [31:0] imm_out;

    ImmGen u_imm_gen(
        .inst (instruction),
        .imm  (imm_out)
    );

    // ============================================================
    // Register file
    // ============================================================
    wire [31:0] reg_out1, reg_out2;
    wire [31:0] write_data;

    // During load_pending, the destination register is the saved load_rd
    wire [4:0] wb_rd = load_pending ? load_rd : rd;

    Register u_register(
        .clk          (clk),
        .rst_n        (internal_rst_n),
        .RegWrite     (gated_RegWrite),
        .rs1          (rs1),
        .rs2          (rs2),
        .rd           (wb_rd),
        .write_data   (write_data),
        .reg_out1     (reg_out1),
        .reg_out2     (reg_out2),
        .dbg_reg_addr (dbg_reg_addr),
        .dbg_reg_data (dbg_reg_data)
    );

    // ============================================================
    // ALU
    // ============================================================
    wire [3:0]  alu_ctrl;
    wire [31:0] alu_result;
    wire        zero;
    wire        alu_busy;
    wire [31:0] pc_out, pc_plus4, pc_dbg;

    // ALU input 1 MUX: reg_out1 or PC (for AUIPC)
    wire [31:0] alu_in1 = ALUSrc1 ? pc_out : reg_out1;

    // ALU input 2 MUX: reg_out2 or immediate
    wire [31:0] alu_in2 = ALUSrc ? imm_out : reg_out2;

    ALUControl u_alu_control(
        .alu_op   (ALUOp),
        .funct3   (funct3),
        .funct7   (funct7),
        .opcode_5 (opcode[5]),
        .alu_ctrl (alu_ctrl)
    );

    // Generate start_long_op pulse for MUL/DIV
    assign is_mul_div = (alu_ctrl == 4'b1010) || (alu_ctrl == 4'b1011); // CTRL_MUL or CTRL_DIV
    assign start_long_op = is_mul_div & cpu_step_sync & ~load_pending & !long_active & !alu_busy;
    assign long_wait = is_mul_div & (start_long_op | alu_busy);
    assign long_complete = is_mul_div & long_active & !alu_busy;

    ALU u_alu(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .a             (alu_in1),
        .b             (alu_in2),
        .alu_ctrl      (alu_ctrl),
        .start_long_op (start_long_op),
        .result        (alu_result),
        .zero          (zero),
        .busy          (alu_busy)
    );

    // ============================================================
    // Branch condition logic
    // ============================================================
    reg branch_taken;
    always @(*) begin
        case (funct3)
            3'b000:  branch_taken = (reg_out1 == reg_out2);                        // BEQ
            3'b001:  branch_taken = (reg_out1 != reg_out2);                        // BNE
            3'b100:  branch_taken = ($signed(reg_out1) < $signed(reg_out2));       // BLT
            3'b101:  branch_taken = ($signed(reg_out1) >= $signed(reg_out2));      // BGE
            3'b110:  branch_taken = (reg_out1 < reg_out2);                         // BLTU
            3'b111:  branch_taken = (reg_out1 >= reg_out2);                        // BGEU
            default: branch_taken = 1'b0;
        endcase
    end

    // ============================================================
    // PC select logic
    // ============================================================
    wire [1:0] pc_sel;
    assign pc_sel = Jump                     ? 2'b01 :  // JAL: PC + imm
                    JumpReg                  ? 2'b10 :  // JALR: rs1 + imm
                    (Branch && branch_taken)  ? 2'b01 : // Branch taken
                    2'b00;                               // Default: PC + 4

    // JALR target = rs1 + imm (ALU: ALUSrc=1, ALUOp=00 -> ADD)
    wire [31:0] jalr_target = alu_result;

    // ============================================================
    // IFetch (PC + IMem)
    // Load Cycle 1 (MemRead && !load_pending): Freeze PC, stop instruction progression
    // Load Cycle 2 (load_pending): Keep PC frozen, release once data is returned
    // ============================================================
    // Freeze PC when load enters cycle 1
    wire load_freeze = (MemRead & ~load_pending);
    IFetch u_ifetch(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .pc_sel        ((load_pending || long_wait) ? 2'b00 : pc_sel),
        .imm           (imm_out),
        .jalr_target   (jalr_target),
        .inst          (instruction),
        .pc_out        (pc_out),
        .pc_plus4      (pc_plus4),
        .pc_dbg        (pc_dbg),
        .cpu_halt      (~cpu_step_sync | load_freeze | long_wait),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),
        .dbg_inst_led  (imem_dbg_led)
    );

    assign dbg_pc = pc_dbg;

    // ============================================================
    // Data Memory
    // ============================================================
    wire [31:0] mem_read_data;

    DataMem u_data_memory(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .MemWrite      (gated_MemWrite),
        .addr          (alu_result),
        .writeData     (reg_out2),
        .load_funct3   (funct3),
        .readData      (mem_read_data),
        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (dmem_rd_data)
    );

    // ============================================================
    // Write-back MUX (4:1)
    // 00=ALU result, 01=Mem read, 10=PC+4, 11=Imm (LUI)
    // Force selection of mem_read_data during load_pending
    // ============================================================
    assign write_data = load_pending   ? mem_read_data :
                        (WBSel == 2'b00) ? alu_result    :
                        (WBSel == 2'b01) ? mem_read_data :
                        (WBSel == 2'b10) ? pc_plus4      :
                        imm_out;  // 2'b11: LUI

endmodule
