`timescale 1ns / 1ps

module scan_to_ascii(
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] scan_code,
    input  wire       scan_ready,
    output reg  [7:0] ascii_code,
    output reg        ascii_valid
);

    reg break_code;
    reg extended_code;
    reg [255:0] key_down;
    reg [7:0] mapped_ascii;

    always @(*) begin
        case (scan_code)
            8'h1C: mapped_ascii = "A";
            8'h32: mapped_ascii = "B";
            8'h21: mapped_ascii = "C";
            8'h23: mapped_ascii = "D";
            8'h24: mapped_ascii = "E";
            8'h2B: mapped_ascii = "F";
            8'h34: mapped_ascii = "G";
            8'h33: mapped_ascii = "H";
            8'h43: mapped_ascii = "I";
            8'h3B: mapped_ascii = "J";
            8'h42: mapped_ascii = "K";
            8'h4B: mapped_ascii = "L";
            8'h3A: mapped_ascii = "M";
            8'h31: mapped_ascii = "N";
            8'h44: mapped_ascii = "O";
            8'h4D: mapped_ascii = "P";
            8'h15: mapped_ascii = "Q";
            8'h2D: mapped_ascii = "R";
            8'h1B: mapped_ascii = "S";
            8'h2C: mapped_ascii = "T";
            8'h3C: mapped_ascii = "U";
            8'h2A: mapped_ascii = "V";
            8'h1D: mapped_ascii = "W";
            8'h22: mapped_ascii = "X";
            8'h35: mapped_ascii = "Y";
            8'h1A: mapped_ascii = "Z";
            8'h45: mapped_ascii = "0";
            8'h16: mapped_ascii = "1";
            8'h1E: mapped_ascii = "2";
            8'h26: mapped_ascii = "3";
            8'h25: mapped_ascii = "4";
            8'h2E: mapped_ascii = "5";
            8'h36: mapped_ascii = "6";
            8'h3D: mapped_ascii = "7";
            8'h3E: mapped_ascii = "8";
            8'h46: mapped_ascii = "9";
            8'h29: mapped_ascii = " ";
            8'h5A: mapped_ascii = 8'h0A;
            8'h66: mapped_ascii = 8'h08;
            8'h0E: mapped_ascii = "`";
            8'h4E: mapped_ascii = "-";
            8'h55: mapped_ascii = "=";
            8'h54: mapped_ascii = "[";
            8'h5B: mapped_ascii = "]";
            8'h5D: mapped_ascii = "\\";
            8'h4C: mapped_ascii = ";";
            8'h52: mapped_ascii = "'";
            8'h41: mapped_ascii = ",";
            8'h49: mapped_ascii = ".";
            8'h4A: mapped_ascii = "/";
            default: mapped_ascii = 8'h00;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            break_code   <= 1'b0;
            extended_code <= 1'b0;
            key_down     <= 256'd0;
            ascii_code   <= " ";
            ascii_valid  <= 1'b0;
        end else begin
            ascii_valid <= 1'b0;

            if (scan_ready) begin
                if (scan_code == 8'hE0) begin
                    extended_code <= 1'b1;
                end else if (scan_code == 8'hF0) begin
                    break_code <= 1'b1;
                end else if (break_code) begin
                    key_down[scan_code] <= 1'b0;
                    break_code <= 1'b0;
                    extended_code <= 1'b0;
                end else begin
                    if (!extended_code && (mapped_ascii != 8'h00) && !key_down[scan_code]) begin
                        ascii_code  <= mapped_ascii;
                        ascii_valid <= 1'b1;
                    end
                    if (!extended_code && (mapped_ascii != 8'h00))
                        key_down[scan_code] <= 1'b1;
                    extended_code <= 1'b0;
                end
            end
        end
    end

endmodule
