module cpu_top_pipeline(
    input wire clk,
    input wire rst_n,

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

    // debug led outputs
    output wire        rst_led_debug,
    output wire        imem_dbg_led
);

    // ============================================================
    // Internal reset
    // ============================================================
    wire internal_rst_n = rst_n & ~cpu_reset;

    assign rst_led_debug = internal_rst_n;

    // ============================================================
    // cpu_step synchronizer
    // ============================================================
    reg cpu_step_sync;
    always @(negedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n)
            cpu_step_sync <= 1'b0;
        else
            cpu_step_sync <= cpu_step;
    end

    wire pipe_enable = cpu_step_sync;

    // ============================================================
    // Cycle counter: counts every pipe_enable tick
    // ============================================================
    reg [31:0] cycle_cnt;
    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n)
            cycle_cnt <= 32'd0;
        else if (pipe_enable)
            cycle_cnt <= cycle_cnt + 32'd1;
    end
    assign cycle_count = cycle_cnt;

    // ============================================================
    // Hazard / Flush signals (defined early, computed later)
    // ============================================================
    wire        stall;         // load-use hazard stall (ID stage)
    wire        flush;
    wire [31:0] flush_target;

    // Synchronous BRAM Wait logic
    wire        mem_stall_req;
    wire        alu_busy;      // ALU busy for MUL/DIV
    wire        ex_long_stall;
    wire        global_stall = stall | mem_stall_req | ex_long_stall;

    // ============================================================
    //                    IF STAGE
    // ============================================================
    wire [31:0] instruction, pc_out, pc_plus4;

    wire [1:0] pc_sel_pipe = flush ? 2'b10 : 2'b00;

    IFetch u_ifetch(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .pc_sel        (pc_sel_pipe),
        .imm           (32'b0),
        .jalr_target   (flush_target),
        .inst          (instruction),
        .pc_out        (pc_out),
        .pc_plus4      (pc_plus4),
        .cpu_halt      (~pipe_enable | global_stall),
        .inst_dbg_en   (inst_dbg_en),
        .inst_wr_en    (inst_wr_en),
        .inst_dbg_addr (inst_dbg_addr),
        .inst_wr_data  (inst_wr_data),
        .inst_rd_data  (inst_rd_data),
        .dbg_inst_led  (imem_dbg_led)
    );

    // ============================================================
    //                IF/ID Pipeline Register
    // ============================================================
    reg [31:0] IF_ID_pc;
    reg [31:0] IF_ID_pc_plus4;
    reg [31:0] IF_ID_inst;

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            IF_ID_pc       <= 32'b0;
            IF_ID_pc_plus4 <= 32'b0;
            IF_ID_inst     <= 32'h00000013;
        end else if (pipe_enable) begin
            if (flush) begin
                IF_ID_pc       <= 32'b0;
                IF_ID_pc_plus4 <= 32'b0;
                IF_ID_inst     <= 32'h00000013;
            end else if (!global_stall) begin
                IF_ID_pc       <= pc_out;
                IF_ID_pc_plus4 <= pc_plus4;
                IF_ID_inst     <= instruction;
            end
        end
    end

    // ============================================================
    //                    ID STAGE
    // ============================================================
    wire [6:0] id_opcode = IF_ID_inst[6:0];
    wire [4:0] id_rd     = IF_ID_inst[11:7];
    wire [2:0] id_funct3 = IF_ID_inst[14:12];
    wire [4:0] id_rs1    = IF_ID_inst[19:15];
    wire [4:0] id_rs2    = IF_ID_inst[24:20];
    wire [6:0] id_funct7 = IF_ID_inst[31:25];

    // Control Unit
    wire        id_RegWrite, id_ALUSrc, id_ALUSrc1;
    wire        id_MemWrite, id_MemRead;
    wire        id_Branch, id_Jump, id_JumpReg;
    wire [1:0]  id_ALUOp, id_WBSel;

    Controller u_control(
        .opcode   (id_opcode),
        .RegWrite (id_RegWrite),
        .ALUSrc   (id_ALUSrc),
        .ALUSrc1  (id_ALUSrc1),
        .MemWrite (id_MemWrite),
        .MemRead  (id_MemRead),
        .Branch   (id_Branch),
        .Jump     (id_Jump),
        .JumpReg  (id_JumpReg),
        .ALUOp    (id_ALUOp),
        .WBSel    (id_WBSel)
    );

    // Immediate Generator
    wire [31:0] id_imm;
    ImmGen u_imm_gen(
        .inst (IF_ID_inst),
        .imm  (id_imm)
    );

    // ALU Control
    wire [3:0] id_alu_ctrl;
    ALUControl u_alu_control(
        .alu_op   (id_ALUOp),
        .funct3   (id_funct3),
        .funct7   (id_funct7),
        .opcode_5 (id_opcode[5]),
        .alu_ctrl (id_alu_ctrl)
    );

    // Register File
    wire [31:0] id_reg_out1, id_reg_out2;
    wire [31:0] wb_write_data;
    wire [4:0]  wb_rd;
    wire        wb_RegWrite;

    Register u_register(
        .clk          (clk),
        .rst_n        (internal_rst_n),
        .RegWrite     (wb_RegWrite & pipe_enable & !ex_long_stall),
        .rs1          (id_rs1),
        .rs2          (id_rs2),
        .rd           (wb_rd),
        .write_data   (wb_write_data),
        .reg_out1     (id_reg_out1),
        .reg_out2     (id_reg_out2),
        .dbg_reg_addr (dbg_reg_addr),
        .dbg_reg_data (dbg_reg_data)
    );

    // ===========================================================
    // Fix 1: WB-to-ID Bypass (resolves data hazards with 3-instruction distance)
    // ===========================================================
    wire [31:0] id_rs1_final = (wb_RegWrite && wb_rd != 5'b0 && wb_rd == id_rs1) ?
                                wb_write_data : id_reg_out1;
    wire [31:0] id_rs2_final = (wb_RegWrite && wb_rd != 5'b0 && wb_rd == id_rs2) ?
                                wb_write_data : id_reg_out2;

    // ============================================================
    //               ID/EX Pipeline Register
    // ============================================================
    reg [31:0] ID_EX_pc;
    reg [31:0] ID_EX_pc_plus4;
    reg [31:0] ID_EX_rs1_data;
    reg [31:0] ID_EX_rs2_data;
    reg [31:0] ID_EX_imm;
    reg [4:0]  ID_EX_rd;
    reg [4:0]  ID_EX_rs1;
    reg [4:0]  ID_EX_rs2;
    reg [2:0]  ID_EX_funct3;
    reg [3:0]  ID_EX_alu_ctrl;
    reg        ID_EX_ALUSrc;
    reg        ID_EX_ALUSrc1;
    reg        ID_EX_MemWrite;
    reg        ID_EX_MemRead;
    reg        ID_EX_RegWrite;
    reg        ID_EX_Branch;
    reg        ID_EX_Jump;
    reg        ID_EX_JumpReg;
    reg [1:0]  ID_EX_WBSel;

    assign dbg_pc = ID_EX_pc;

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            ID_EX_pc       <= 32'b0;
            ID_EX_pc_plus4 <= 32'b0;
            ID_EX_rs1_data <= 32'b0;
            ID_EX_rs2_data <= 32'b0;
            ID_EX_imm      <= 32'b0;
            ID_EX_rd       <= 5'b0;
            ID_EX_rs1      <= 5'b0;
            ID_EX_rs2      <= 5'b0;
            ID_EX_funct3   <= 3'b0;
            ID_EX_alu_ctrl <= 4'b0;
            ID_EX_ALUSrc   <= 1'b0;
            ID_EX_ALUSrc1  <= 1'b0;
            ID_EX_MemWrite <= 1'b0;
            ID_EX_MemRead  <= 1'b0;
            ID_EX_RegWrite <= 1'b0;
            ID_EX_Branch   <= 1'b0;
            ID_EX_Jump     <= 1'b0;
            ID_EX_JumpReg  <= 1'b0;
            ID_EX_WBSel   <= 2'b0;
        end else if (pipe_enable) begin
            if (mem_stall_req || ex_long_stall) begin
                // Freeze ID_EX: do nothing, keep existing values
            end else if (flush || stall) begin
                ID_EX_RegWrite <= 1'b0;
                ID_EX_MemWrite <= 1'b0;
                ID_EX_MemRead  <= 1'b0;
                ID_EX_Branch   <= 1'b0;
                ID_EX_Jump     <= 1'b0;
                ID_EX_JumpReg  <= 1'b0;
                ID_EX_ALUSrc   <= 1'b0;
                ID_EX_ALUSrc1  <= 1'b0;
                ID_EX_WBSel   <= 2'b0;
                ID_EX_rd       <= 5'b0;
                ID_EX_rs1      <= 5'b0;
                ID_EX_rs2      <= 5'b0;
                ID_EX_pc       <= 32'b0;
                ID_EX_pc_plus4 <= 32'b0;
                ID_EX_rs1_data <= 32'b0;
                ID_EX_rs2_data <= 32'b0;
                ID_EX_imm      <= 32'b0;
                ID_EX_funct3   <= 3'b0;
                ID_EX_alu_ctrl <= 4'b0;
            end else begin
                ID_EX_pc       <= IF_ID_pc;
                ID_EX_pc_plus4 <= IF_ID_pc_plus4;
                ID_EX_rs1_data <= id_rs1_final;   // Modified: use bypassed value
                ID_EX_rs2_data <= id_rs2_final;   // Modified: use bypassed value
                ID_EX_imm      <= id_imm;
                ID_EX_rd       <= id_rd;
                ID_EX_rs1      <= id_rs1;
                ID_EX_rs2      <= id_rs2;
                ID_EX_funct3   <= id_funct3;
                ID_EX_alu_ctrl <= id_alu_ctrl;
                ID_EX_ALUSrc   <= id_ALUSrc;
                ID_EX_ALUSrc1  <= id_ALUSrc1;
                ID_EX_MemWrite <= id_MemWrite;
                ID_EX_MemRead  <= id_MemRead;
                ID_EX_RegWrite <= id_RegWrite;
                ID_EX_Branch   <= id_Branch;
                ID_EX_Jump     <= id_Jump;
                ID_EX_JumpReg  <= id_JumpReg;
                ID_EX_WBSel   <= id_WBSel;
            end
        end
    end

    // ============================================================
    //                    EX STAGE
    // ============================================================

    // ---------- Forwarding Unit ----------
    reg [1:0] forward_a, forward_b;

    wire        EX_MEM_RegWrite_w;
    wire [4:0]  EX_MEM_rd_w;
    wire        MEM_WB_RegWrite_w;
    wire [4:0]  MEM_WB_rd_w;

    always @(*) begin
        // Forward A
        if (EX_MEM_RegWrite_w && EX_MEM_rd_w != 5'b0 && EX_MEM_rd_w == ID_EX_rs1)
            forward_a = 2'b10;
        else if (MEM_WB_RegWrite_w && MEM_WB_rd_w != 5'b0 && MEM_WB_rd_w == ID_EX_rs1)
            forward_a = 2'b01;
        else
            forward_a = 2'b00;

        // Forward B
        if (EX_MEM_RegWrite_w && EX_MEM_rd_w != 5'b0 && EX_MEM_rd_w == ID_EX_rs2)
            forward_b = 2'b10;
        else if (MEM_WB_RegWrite_w && MEM_WB_rd_w != 5'b0 && MEM_WB_rd_w == ID_EX_rs2)
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end

    // ===========================================================
    // Fix 2: EX/MEM forwarding needs to select the correct forward value based on WBSel
    // (Resolves issues where instructions like LUI/JAL forward incorrect values from EX_MEM)
    // ===========================================================
    // Forward declaration wire aliases for EX_MEM registers
    wire [31:0] EX_MEM_alu_result_w;
    wire [31:0] EX_MEM_pc_plus4_w;
    wire [31:0] EX_MEM_imm_w;
    wire [1:0]  EX_MEM_WBSel_w;

    wire [31:0] ex_mem_forward_val =
        (EX_MEM_WBSel_w == 2'b10) ? EX_MEM_pc_plus4_w :
        (EX_MEM_WBSel_w == 2'b11) ? EX_MEM_imm_w :
                                     EX_MEM_alu_result_w;

    // ---------- ALU Input MUX with Forwarding ----------
    wire [31:0] real_rs1 = (forward_a == 2'b10) ? ex_mem_forward_val :  // Modified
                           (forward_a == 2'b01) ? wb_write_data :
                                                  ID_EX_rs1_data;

    wire [31:0] real_rs2 = (forward_b == 2'b10) ? ex_mem_forward_val :  // Modified
                           (forward_b == 2'b01) ? wb_write_data :
                                                  ID_EX_rs2_data;

    wire [31:0] ex_alu_in1 = ID_EX_ALUSrc1 ? ID_EX_pc : real_rs1;
    wire [31:0] ex_alu_in2 = ID_EX_ALUSrc  ? ID_EX_imm : real_rs2;

    // ---------- ALU ----------
    wire [31:0] ex_alu_result;
    wire        ex_zero;

    // Generate start_long_op pulse for MUL/DIV in EX stage
    wire ex_is_mul_div = (ID_EX_alu_ctrl == 4'b1010) || (ID_EX_alu_ctrl == 4'b1011);
    reg  ex_long_active;
    wire start_long_op = ex_is_mul_div & pipe_enable & !ex_long_active & !alu_busy;
    assign ex_long_stall = ex_is_mul_div & (start_long_op | alu_busy);

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n)
            ex_long_active <= 1'b0;
        else if (pipe_enable) begin
            if (start_long_op)
                ex_long_active <= 1'b1;
            else if (ex_long_active && !alu_busy)
                ex_long_active <= 1'b0;
            else if (!ex_is_mul_div)
                ex_long_active <= 1'b0;
        end
    end

    ALU u_alu(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .a             (ex_alu_in1),
        .b             (ex_alu_in2),
        .alu_ctrl      (ID_EX_alu_ctrl),
        .start_long_op (start_long_op),
        .result        (ex_alu_result),
        .zero          (ex_zero),
        .busy          (alu_busy)
    );

    // ---------- Branch Condition ----------
    reg ex_branch_cond;
    always @(*) begin
        case (ID_EX_funct3)
            3'b000:  ex_branch_cond = (real_rs1 == real_rs2);
            3'b001:  ex_branch_cond = (real_rs1 != real_rs2);
            3'b100:  ex_branch_cond = ($signed(real_rs1) < $signed(real_rs2));
            3'b101:  ex_branch_cond = ($signed(real_rs1) >= $signed(real_rs2));
            3'b110:  ex_branch_cond = (real_rs1 < real_rs2);
            3'b111:  ex_branch_cond = (real_rs1 >= real_rs2);
            default: ex_branch_cond = 1'b0;
        endcase
    end

    // ---------- Branch/Jump Flush Decision ----------
    wire ex_taken = (ID_EX_Branch & ex_branch_cond) | ID_EX_Jump | ID_EX_JumpReg;

    assign flush_target = ID_EX_JumpReg ? (ex_alu_result & 32'hFFFFFFFE)
                                         : (ID_EX_pc + ID_EX_imm);
    assign flush = ex_taken;

    // ============================================================
    //              EX/MEM Pipeline Register
    // ============================================================
    reg [31:0] EX_MEM_alu_result;
    reg [31:0] EX_MEM_rs2_data;
    reg [31:0] EX_MEM_pc_plus4;
    reg [31:0] EX_MEM_imm;
    reg [4:0]  EX_MEM_rd;
    reg [2:0]  EX_MEM_funct3;
    reg        EX_MEM_MemWrite;
    reg        EX_MEM_MemRead;
    reg        EX_MEM_RegWrite;
    reg [1:0]  EX_MEM_WBSel;

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            EX_MEM_alu_result <= 32'b0;
            EX_MEM_rs2_data   <= 32'b0;
            EX_MEM_pc_plus4   <= 32'b0;
            EX_MEM_imm        <= 32'b0;
            EX_MEM_rd         <= 5'b0;
            EX_MEM_funct3     <= 3'b0;
            EX_MEM_MemWrite   <= 1'b0;
            EX_MEM_MemRead    <= 1'b0;
            EX_MEM_RegWrite   <= 1'b0;
            EX_MEM_WBSel     <= 2'b0;
        end else if (pipe_enable && !mem_stall_req && !ex_long_stall) begin
            // Hold EX_MEM registers unchanged during stalls to keep the address stable
            EX_MEM_alu_result <= ex_alu_result;
            EX_MEM_rs2_data   <= real_rs2;
            EX_MEM_pc_plus4   <= ID_EX_pc_plus4;
            EX_MEM_imm        <= ID_EX_imm;
            EX_MEM_rd         <= ID_EX_rd;
            EX_MEM_funct3     <= ID_EX_funct3;
            EX_MEM_MemWrite   <= ID_EX_MemWrite;
            EX_MEM_MemRead    <= ID_EX_MemRead;
            EX_MEM_RegWrite   <= ID_EX_RegWrite;
            EX_MEM_WBSel     <= ID_EX_WBSel;
        end
    end

    // Wire aliases for forwarding unit
    assign EX_MEM_RegWrite_w   = EX_MEM_RegWrite;
    assign EX_MEM_rd_w         = EX_MEM_rd;
    assign EX_MEM_alu_result_w = EX_MEM_alu_result;
    assign EX_MEM_pc_plus4_w   = EX_MEM_pc_plus4;   // Added
    assign EX_MEM_imm_w        = EX_MEM_imm;        // Added
    assign EX_MEM_WBSel_w      = EX_MEM_WBSel;      // Added

    // ============================================================
    //                    MEM STAGE
    // ============================================================
    wire [31:0] mem_read_data;

    // Store does not stall, no gating needed beyond pipe_enable
    wire mem_MemWrite_gated = EX_MEM_MemWrite & pipe_enable & !ex_long_stall;

    DataMem u_data_memory(
        .clk           (clk),
        .rst_n         (internal_rst_n),
        .MemWrite      (mem_MemWrite_gated),
        .addr          (EX_MEM_alu_result),
        .writeData     (EX_MEM_rs2_data),
        .load_funct3   (EX_MEM_funct3),
        .readData      (mem_read_data),
        .dmem_dbg_en   (dmem_dbg_en),
        .dmem_wr_en    (dmem_wr_en),
        .dmem_dbg_addr (dmem_dbg_addr),
        .dmem_wr_data  (dmem_wr_data),
        .dmem_rd_data  (dmem_rd_data)
    );

    // ============================================================
    //              MEM/WB Pipeline Register
    // ============================================================
    reg [31:0] MEM_WB_alu_result;
    reg [31:0] MEM_WB_mem_data;
    reg [31:0] MEM_WB_pc_plus4;
    reg [31:0] MEM_WB_imm;
    reg [4:0]  MEM_WB_rd;
    reg        MEM_WB_RegWrite;
    reg [1:0]  MEM_WB_WBSel;

    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n) begin
            MEM_WB_alu_result <= 32'b0;
            MEM_WB_mem_data   <= 32'b0;
            MEM_WB_pc_plus4   <= 32'b0;
            MEM_WB_imm        <= 32'b0;
            MEM_WB_rd         <= 5'b0;
            MEM_WB_RegWrite   <= 1'b0;
            MEM_WB_WBSel     <= 2'b0;
        end else if (pipe_enable && !ex_long_stall) begin
            if (mem_stall_req) begin
                // Cycle 1 of load stall: insert bubble, do not write to WB stage
                MEM_WB_RegWrite  <= 1'b0;
                MEM_WB_rd        <= 5'b0;
                MEM_WB_WBSel     <= 2'b0;
            end else begin
                MEM_WB_alu_result <= EX_MEM_alu_result;
                MEM_WB_mem_data   <= mem_read_data;
                MEM_WB_pc_plus4   <= EX_MEM_pc_plus4;
                MEM_WB_imm        <= EX_MEM_imm;
                MEM_WB_rd         <= EX_MEM_rd;
                MEM_WB_RegWrite   <= EX_MEM_RegWrite;
                MEM_WB_WBSel     <= EX_MEM_WBSel;
            end
        end
    end

    // Wire aliases for forwarding unit
    assign MEM_WB_RegWrite_w = MEM_WB_RegWrite;
    assign MEM_WB_rd_w       = MEM_WB_rd;

    // ============================================================
    //                    WB STAGE
    // ============================================================
    assign wb_rd   = MEM_WB_rd;
    assign wb_RegWrite = MEM_WB_RegWrite;

    assign wb_write_data = (MEM_WB_WBSel == 2'b00) ? MEM_WB_alu_result :
                           (MEM_WB_WBSel == 2'b01) ? MEM_WB_mem_data   :
                           (MEM_WB_WBSel == 2'b10) ? MEM_WB_pc_plus4   :
                                                      MEM_WB_imm;

    // ============================================================
    //          Hazard Detection Unit (Load-Use Stall)
    // ============================================================
    wire id_uses_rs2 = (id_opcode == 7'b0110011) ||
                       (id_opcode == 7'b1100011) ||
                       (id_opcode == 7'b0100011);

    assign stall = ID_EX_MemRead &&
                   (ID_EX_rd != 5'b0) &&
                   ((ID_EX_rd == id_rs1) ||
                    (id_uses_rs2 && ID_EX_rd == id_rs2));

    // ============================================================
    //  Synchronous BRAM Wait: load stalls for one cycle in MEM stage
    // ============================================================
    reg mem_wait_q;
    always @(posedge clk or negedge internal_rst_n) begin
        if (!internal_rst_n)
            mem_wait_q <= 1'b0;
        else if (pipe_enable)
            mem_wait_q <= mem_stall_req;
    end
    
    assign mem_stall_req = EX_MEM_MemRead & ~mem_wait_q;

endmodule