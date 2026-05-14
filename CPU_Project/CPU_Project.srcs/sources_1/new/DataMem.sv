module DataMem(
    input wire clk,                 // CPU Clock (e.g., 25MHz)
    input wire rst,                 // Asynchronous Reset (Active Low)
    
    // --- Standard CPU Interface ---
    input wire MemWrite,            // Write Enable from the Control Unit
    input wire [31:0] address,         // Memory Address from the ALU
    input wire [31:0] writeData,    // Data to be written (from Register File Read Data 2)
    output wire [31:0] readData,    // Data read out (sent to MUX 6)
    input wire isIOAccess,          // Optional: Determines if the access is for I/O peripherals

    // --- UART Debug Interface (Excerpts from Tutorial) ---
    input wire dmem_dbg_en,         // 1 = Debug Mode enabled, takes over memory control
    input wire dmem_wr_en,          // 1 = Debug Write Enable
    input wire [31:0] dmem_dbg_addr, // Debug Access Address
    input wire [31:0] dmem_wr_data,  // Debug Write Data
    output wire [31:0] dmem_rd_data  // Debug Read Output
);

    // 1. Storage Medium Definition (Enforced BRAM style)
    // 14-bit address maps to 16,384 entries of 32-bit words (64KB total)
    (* ram_style = "block" *) reg [31:0] mem [0:16383];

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
    always @(posedge clk) begin
        if (final_we) begin
            // Using [15:2] for word-aligned addressing (ignores bottom 2 bits)
            mem[final_addr[15:2]] <= final_din; 
        end
        ram_out <= mem[final_addr[15:2]]; // Synchronous Read
    end

    // 5. Output Connections
    assign readData = ram_out;        // Output for CPU MUX 6
    assign dmem_rd_data = ram_out;    // Output for Debug Controller

endmodule