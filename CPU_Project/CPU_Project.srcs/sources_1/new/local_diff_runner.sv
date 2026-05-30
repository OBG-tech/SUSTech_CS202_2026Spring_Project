`timescale 1ns / 1ps

module local_diff_runner #(
    parameter BASE_ADDR = 32'h0000_4000,
    parameter MEM_WAIT_CYCLES = 20,
    parameter WARMUP_CYCLES = 256,
    parameter POLL_RUN_CYCLES = 32,
    parameter DONE_PC_OFFSET = 32'd0,
    parameter DONE_SETTLE_CYCLES = 64
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] num_n,
    input  wire [31:0] num_a,
    input  wire [31:0] num_b,
    input  wire [31:0] dmem_rd_data,
    input  wire [31:0] dbg_reg_data,
    input  wire [31:0] dbg_pc,
    output reg         busy,
    output reg         done_pulse,
    output reg  [31:0] result,
    output reg         cpu_halt,
    output reg         cpu_reset,
    output reg         cpu_step,
    output reg  [4:0]  dbg_reg_addr,
    output reg         dmem_dbg_en,
    output reg         dmem_wr_en,
    output reg  [31:0] dmem_dbg_addr,
    output reg  [31:0] dmem_wr_data
);

    localparam S_IDLE       = 5'd0;
    localparam S_HALT       = 5'd1;
    localparam S_RESET      = 5'd2;
    localparam S_WRITE_SENT = 5'd3;
    localparam S_WAIT_SENT  = 5'd4;
    localparam S_RELEASE    = 5'd5;
    localparam S_WARMUP     = 5'd6;
    localparam S_HALT2      = 5'd7;
    localparam S_READ_TP    = 5'd8;
    localparam S_WAIT_TP    = 5'd9;
    localparam S_WRITE_A    = 5'd10;
    localparam S_WAIT_A     = 5'd11;
    localparam S_WRITE_B    = 5'd12;
    localparam S_WAIT_B     = 5'd13;
    localparam S_WRITE_N    = 5'd14;
    localparam S_WAIT_N     = 5'd15;
    localparam S_RELEASE2   = 5'd16;
    localparam S_POLL_DONE  = 5'd17;
    localparam S_SETTLE     = 5'd18;
    localparam S_HALT3      = 5'd19;
    localparam S_READ_C     = 5'd20;
    localparam S_WAIT_C     = 5'd21;
    localparam S_LATCH      = 5'd22;
    localparam S_RESET2     = 5'd23;
    localparam S_HALT_DONE  = 5'd24;
    localparam S_READ_DONE  = 5'd25;
    localparam S_WAIT_DONE  = 5'd26;

    reg [4:0] state;
    reg [15:0] wait_cnt;
    reg [31:0] done_pc_reg;
    reg [31:0] dbg_pc_ff1;
    reg [31:0] dbg_pc_ff2;

    always @(*) begin
        cpu_halt = 1'b1;
        cpu_reset = 1'b0;
        cpu_step = 1'b0;
        dbg_reg_addr = 5'd0;
        dmem_dbg_en = 1'b0;
        dmem_wr_en = 1'b0;
        dmem_dbg_addr = 32'd0;
        dmem_wr_data = 32'd0;

        case (state)
            S_RELEASE, S_WARMUP, S_RELEASE2, S_POLL_DONE, S_SETTLE: begin
                cpu_halt = 1'b0;
                cpu_step = 1'b1;
            end
            default: begin
                cpu_halt = 1'b1;
                cpu_step = 1'b0;
            end
        endcase

        if ((state == S_RESET) || (state == S_RESET2))
            cpu_reset = 1'b1;

        if ((state == S_READ_TP) || (state == S_WAIT_TP))
            dbg_reg_addr = 5'd4;

        case (state)
            S_WRITE_SENT, S_WAIT_SENT: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b1;
                dmem_dbg_addr = BASE_ADDR;
                dmem_wr_data = 32'hFFFF_FFFF;
            end
            S_WRITE_A, S_WAIT_A: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b1;
                dmem_dbg_addr = BASE_ADDR + 32'h4;
                dmem_wr_data = num_a;
            end
            S_WRITE_B, S_WAIT_B: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b1;
                dmem_dbg_addr = BASE_ADDR + 32'h8;
                dmem_wr_data = num_b;
            end
            S_WRITE_N, S_WAIT_N: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b1;
                dmem_dbg_addr = BASE_ADDR;
                dmem_wr_data = num_n;
            end
            S_READ_DONE, S_WAIT_DONE: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b0;
                dmem_dbg_addr = BASE_ADDR;
            end
            S_READ_C, S_WAIT_C: begin
                dmem_dbg_en = 1'b1;
                dmem_wr_en = 1'b0;
                dmem_dbg_addr = BASE_ADDR + 32'hC;
            end
            default: begin
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            wait_cnt <= 16'd0;
            busy <= 1'b0;
            done_pulse <= 1'b0;
            result <= 32'd0;
            done_pc_reg <= 32'd0;
            dbg_pc_ff1 <= 32'd0;
            dbg_pc_ff2 <= 32'd0;
        end else begin
            dbg_pc_ff1 <= dbg_pc;
            dbg_pc_ff2 <= dbg_pc_ff1;
            done_pulse <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        busy <= 1'b1;
                        wait_cnt <= 16'd4;
                        state <= S_HALT;
                    end
                end

                S_HALT: begin
                    if (wait_cnt == 16'd0)
                        state <= S_RESET;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_RESET: begin
                    state <= S_WRITE_SENT;
                end

                S_WRITE_SENT: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_SENT;
                end

                S_WAIT_SENT: begin
                    if (wait_cnt == 16'd0)
                        state <= S_RELEASE;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_RELEASE: begin
                    wait_cnt <= WARMUP_CYCLES;
                    state <= S_WARMUP;
                end

                S_WARMUP: begin
                    if (wait_cnt == 16'd0) begin
                        wait_cnt <= 16'd4;
                        state <= S_HALT2;
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_HALT2: begin
                    if (wait_cnt == 16'd0)
                        state <= S_READ_TP;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_READ_TP: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_TP;
                end

                S_WAIT_TP: begin
                    if (wait_cnt == 16'd0) begin
                        done_pc_reg <= dbg_reg_data + DONE_PC_OFFSET;
                        state <= S_WRITE_A;
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_WRITE_A: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_A;
                end

                S_WAIT_A: begin
                    if (wait_cnt == 16'd0)
                        state <= S_WRITE_B;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_WRITE_B: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_B;
                end

                S_WAIT_B: begin
                    if (wait_cnt == 16'd0)
                        state <= S_WRITE_N;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_WRITE_N: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_N;
                end

                S_WAIT_N: begin
                    if (wait_cnt == 16'd0)
                        state <= S_RESET2;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_RESET2: begin
                    state <= S_RELEASE2;
                end

                S_RELEASE2: begin
                    wait_cnt <= POLL_RUN_CYCLES;
                    state <= S_POLL_DONE;
                end

                S_POLL_DONE: begin
                    if (wait_cnt == 16'd0) begin
                        wait_cnt <= 16'd4;
                        state <= S_HALT_DONE;
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_HALT_DONE: begin
                    if (wait_cnt == 16'd0)
                        state <= S_READ_DONE;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_READ_DONE: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_DONE;
                end

                S_WAIT_DONE: begin
                    if (wait_cnt == 16'd0) begin
                        if (dmem_rd_data == 32'hFFFF_FFFF) begin
                            state <= S_READ_C;
                        end else begin
                            wait_cnt <= POLL_RUN_CYCLES;
                            state <= S_POLL_DONE;
                        end
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_SETTLE: begin
                    if (wait_cnt == 16'd0) begin
                        wait_cnt <= 16'd4;
                        state <= S_HALT3;
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_HALT3: begin
                    if (wait_cnt == 16'd0)
                        state <= S_READ_C;
                    else
                        wait_cnt <= wait_cnt - 16'd1;
                end

                S_READ_C: begin
                    wait_cnt <= MEM_WAIT_CYCLES;
                    state <= S_WAIT_C;
                end

                S_WAIT_C: begin
                    if (wait_cnt == 16'd0) begin
                        result <= dmem_rd_data;
                        state <= S_LATCH;
                    end else begin
                        wait_cnt <= wait_cnt - 16'd1;
                    end
                end

                S_LATCH: begin
                    done_pulse <= 1'b1;
                    busy <= 1'b0;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
