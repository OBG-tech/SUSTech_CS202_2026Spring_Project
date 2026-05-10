module imem #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 14,
    parameter MEM_WORDS  = 1024,

    parameter CLK_FREQ   = 100000000,
    parameter UART_BPS   = 115200
)(
    input  wire                   clka,
    input  wire                   rst_n,

    // CPU instruction read port. addra is a word address, e.g. pc[15:2].
    input  wire [ADDR_WIDTH-1:0]  addra,
    output reg  [DATA_WIDTH-1:0]  douta,

    // UART program loading port
    input  wire                   write_flag,
    input  wire                   rx,

    output reg                    load_done,
    output reg  [31:0]            load_word_count
);

    wire [7:0] rx_data_wire;
    wire       rx_done_wire;

    uart_rx #(
        .CLK_FREQ  (CLK_FREQ),
        .BAUD_RATE (UART_BPS)
    ) uart_rx_core (
        .clk     (clka),
        .rst_n   (rst_n),
        .rx      (rx),
        .rx_done (rx_done_wire),
        .rx_data (rx_data_wire)
    );

    // instruction memory
    reg [DATA_WIDTH-1:0] imem [0:MEM_WORDS-1];

    // UART loader state for ASCII hex words:
    // 000fa083
    // 00f0f093
    reg [2:0]  nibble_cnt;
    reg [31:0] word_buf;
    reg [31:0] wr_addr;

    reg write_flag_d;

    wire write_flag_posedge;
    wire write_flag_negedge;

    assign write_flag_posedge =  write_flag & ~write_flag_d;
    assign write_flag_negedge = ~write_flag &  write_flag_d;

    function is_hex_char;
        input [7:0] ch;
        begin
            is_hex_char = ((ch >= "0") && (ch <= "9")) ||
                          ((ch >= "a") && (ch <= "f")) ||
                          ((ch >= "A") && (ch <= "F"));
        end
    endfunction

    function [3:0] hex_value;
        input [7:0] ch;
        begin
            if ((ch >= "0") && (ch <= "9")) begin
                hex_value = ch - "0";
            end else if ((ch >= "a") && (ch <= "f")) begin
                hex_value = ch - "a" + 4'd10;
            end else begin
                hex_value = ch - "A" + 4'd10;
            end
        end
    endfunction

    always @(posedge clka or negedge rst_n) begin
        if (!rst_n) begin
            write_flag_d    <= 1'b0;
            nibble_cnt      <= 3'd0;
            word_buf        <= 32'd0;
            wr_addr         <= 32'd0;
            load_done       <= 1'b0;
            load_word_count <= 32'd0;
        end else begin
            write_flag_d <= write_flag;

            if (write_flag_posedge) begin
                nibble_cnt      <= 3'd0;
                word_buf        <= 32'd0;
                wr_addr         <= 32'd0;
                load_done       <= 1'b0;
                load_word_count <= 32'd0;
            end

            if (write_flag_negedge) begin
                load_done <= 1'b1;
            end

            // Load one 32-bit instruction after every 8 ASCII hex digits.
            // Newlines and other separators are ignored.
            if (write_flag && rx_done_wire && is_hex_char(rx_data_wire)) begin
                if (nibble_cnt == 3'd7) begin
                    if (wr_addr < MEM_WORDS) begin
                        imem[wr_addr] <= {word_buf[27:0], hex_value(rx_data_wire)};
                        wr_addr         <= wr_addr + 1'b1;
                        load_word_count <= load_word_count + 1'b1;
                    end

                    nibble_cnt <= 3'd0;
                    word_buf   <= 32'd0;
                end else begin
                    word_buf   <= {word_buf[27:0], hex_value(rx_data_wire)};
                    nibble_cnt <= nibble_cnt + 1'b1;
                end
            end
        end
    end

    always @(posedge clka) begin
        if (addra < MEM_WORDS) begin
            douta <= imem[addra];
        end else begin
            douta <= {DATA_WIDTH{1'b0}};
        end
    end

endmodule
