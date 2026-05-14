module DataMem(
<<<<<<< HEAD
    input wire clk,
    input wire rst_n,
=======
    input wire clk,                 // CPU Clock (e.g., 25MHz)
    input wire rst,                 // Asynchronous Reset (Active Low)
    
    // --- Standard CPU Interface ---
    input wire MemWrite,            // Write Enable from the Control Unit
    input wire [31:0] address,         // Memory Address from the ALU
    input wire [31:0] writeData,    // Data to be written (from Register File Read Data 2)
    output wire [31:0] readData,    // Data read out (sent to MUX 6)
    input wire isIOAccess,          // Optional: Determines if the access is for I/O peripherals
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c

    // CPU interface
    input wire        MemWrite,
    input wire [31:0] addr,
    input wire [31:0] writeData,
    output wire [31:0] readData,

    // Debug interface
    input wire        dmem_dbg_en,
    input wire        dmem_wr_en,
    input wire [31:0] dmem_dbg_addr,
    input wire [31:0] dmem_wr_data,
    output wire [31:0] dmem_rd_data
);

    // 1024 words = 4KB data memory
    reg [31:0] mem [0:1023];

<<<<<<< HEAD
    // Write logic (synchronous)
=======
    // 2. Debug Signal Synchronization (Handles Clock Domain Crossing from 100MHz to 25MHz)
    reg dmem_dbg_en_sync;
    reg dmem_wr_en_sync;
    reg [31:0] dmem_dbg_addr_sync;
    reg [31:0] dmem_wr_data_sync;

    always @(negedge clk or negedge rst) begin
        if (~rst) begin
            dmem_dbg_en_sync <= 1'b0;
            dmem_wr_en_sync <= 1'b0;
            dmem_dbg_addr_sync <= 32'b0;
            dmem_wr_data_sync <= 32'b0;
        end else begin
            dmem_dbg_en_sync <= dmem_dbg_en;
            dmem_wr_en_sync <= dmem_wr_en;
            dmem_dbg_addr_sync <= dmem_dbg_addr;
            dmem_wr_data_sync <= dmem_wr_data;
        end
    end

    // 3. Multiplexer (MUX) for Address and Write Enable Selection
    // If Debug is active, use Debug Address; otherwise, use the address calculated by the ALU
    wire [31:0] final_addr = dmem_dbg_en_sync ? dmem_dbg_addr_sync : address;
    
    // Write Enable: Debug Write OR (CPU Write AND NOT I/O Access)
    wire final_we = dmem_dbg_en_sync ? dmem_wr_en_sync : (MemWrite && !isIOAccess);
    
    // Write Data Selection
    wire [31:0] final_din = dmem_dbg_en_sync ? dmem_wr_data_sync : writeData;

    // 4. Synchronous Read/Write Logic (Triggering on clock edge is required for BRAM generation)
    // Choice of posedge/negedge depends on design; tutorial usually suggests alignment with CPU step
    reg [31:0] ram_out;
>>>>>>> eb75b6e0a65df6b0ae3b93e34cadb36f36d53f2c
    always @(posedge clk) begin
        if (dmem_dbg_en) begin
            // Debug write
            if (dmem_wr_en)
                mem[dmem_dbg_addr[11:2]] <= dmem_wr_data;
        end else begin
            // CPU write
            if (MemWrite)
                mem[addr[11:2]] <= writeData;
        end
    end

    // CPU read: combinational (async) for single-cycle
    assign readData = mem[addr[11:2]];

    // Debug read: combinational
    assign dmem_rd_data = mem[dmem_dbg_addr[11:2]];

endmodule