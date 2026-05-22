`timescale 1ns / 1ps

module char_font_rom(
    input  wire [6:0] ascii_code,
    input  wire [3:0] row,
    output reg  [7:0] font_row
);

    reg [6:0] code;
    wire [2:0] glyph_row;

    assign glyph_row = row[3:1];

    always @(*) begin
        if (ascii_code >= 7'h61 && ascii_code <= 7'h7A)
            code = ascii_code - 7'h20;
        else
            code = ascii_code;

        case (code)
            7'h20: font_row = 8'b00000000;
            7'h21: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00011000;
                    3'd1: font_row = 8'b00011000;
                    3'd2: font_row = 8'b00011000;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00000000;
                    3'd6: font_row = 8'b00011000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h2D: begin
                case (glyph_row)
                    3'd3: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h2E: begin
                case (glyph_row)
                    3'd6: font_row = 8'b00011000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h2F: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00000110;
                    3'd1: font_row = 8'b00001100;
                    3'd2: font_row = 8'b00011000;
                    3'd3: font_row = 8'b00110000;
                    3'd4: font_row = 8'b01100000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h30: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01101110;
                    3'd3: font_row = 8'b01110110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h31: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00011000;
                    3'd1: font_row = 8'b00111000;
                    3'd2: font_row = 8'b00011000;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00011000;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h32: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b00000110;
                    3'd3: font_row = 8'b00001100;
                    3'd4: font_row = 8'b00110000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01111110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h33: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b00000110;
                    3'd3: font_row = 8'b00011100;
                    3'd4: font_row = 8'b00000110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h34: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00001100;
                    3'd1: font_row = 8'b00011100;
                    3'd2: font_row = 8'b00101100;
                    3'd3: font_row = 8'b01001100;
                    3'd4: font_row = 8'b01111110;
                    3'd5: font_row = 8'b00001100;
                    3'd6: font_row = 8'b00011110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h35: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b01100000;
                    3'd2: font_row = 8'b01111100;
                    3'd3: font_row = 8'b00000110;
                    3'd4: font_row = 8'b00000110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h36: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h37: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b00001100;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00110000;
                    3'd5: font_row = 8'b00110000;
                    3'd6: font_row = 8'b00110000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h38: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b00111100;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h39: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b00111110;
                    3'd4: font_row = 8'b00000110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h3A: begin
                case (glyph_row)
                    3'd2: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00011000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h3D: begin
                case (glyph_row)
                    3'd2: font_row = 8'b01111110;
                    3'd4: font_row = 8'b01111110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h41: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00011000;
                    3'd1: font_row = 8'b00111100;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01111110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h42: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b01111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h43: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01100000;
                    3'd4: font_row = 8'b01100000;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h44: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111000;
                    3'd1: font_row = 8'b01101100;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01101100;
                    3'd6: font_row = 8'b01111000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h45: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b01100000;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01100000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01111110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h46: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b01100000;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01100000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01100000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h47: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01101110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h48: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01111110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h49: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b00011000;
                    3'd2: font_row = 8'b00011000;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00011000;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4A: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00011110;
                    3'd1: font_row = 8'b00001100;
                    3'd2: font_row = 8'b00001100;
                    3'd3: font_row = 8'b00001100;
                    3'd4: font_row = 8'b01101100;
                    3'd5: font_row = 8'b01101100;
                    3'd6: font_row = 8'b00111000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4B: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01101100;
                    3'd2: font_row = 8'b01111000;
                    3'd3: font_row = 8'b01110000;
                    3'd4: font_row = 8'b01111000;
                    3'd5: font_row = 8'b01101100;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4C: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100000;
                    3'd1: font_row = 8'b01100000;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b01100000;
                    3'd4: font_row = 8'b01100000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01111110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4D: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100011;
                    3'd1: font_row = 8'b01110111;
                    3'd2: font_row = 8'b01111111;
                    3'd3: font_row = 8'b01101011;
                    3'd4: font_row = 8'b01100011;
                    3'd5: font_row = 8'b01100011;
                    3'd6: font_row = 8'b01100011;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4E: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01110110;
                    3'd2: font_row = 8'b01111110;
                    3'd3: font_row = 8'b01111110;
                    3'd4: font_row = 8'b01101110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h4F: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h50: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01100000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01100000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h51: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01101110;
                    3'd5: font_row = 8'b00111100;
                    3'd6: font_row = 8'b00000110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h52: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01111100;
                    3'd4: font_row = 8'b01111000;
                    3'd5: font_row = 8'b01101100;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h53: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100000;
                    3'd3: font_row = 8'b00111100;
                    3'd4: font_row = 8'b00000110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h54: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b01011010;
                    3'd2: font_row = 8'b00011000;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00011000;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h55: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h56: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b01100110;
                    3'd4: font_row = 8'b01100110;
                    3'd5: font_row = 8'b00111100;
                    3'd6: font_row = 8'b00011000;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h57: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100011;
                    3'd1: font_row = 8'b01100011;
                    3'd2: font_row = 8'b01100011;
                    3'd3: font_row = 8'b01101011;
                    3'd4: font_row = 8'b01111111;
                    3'd5: font_row = 8'b01110111;
                    3'd6: font_row = 8'b01100011;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h58: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b00111100;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00111100;
                    3'd5: font_row = 8'b01100110;
                    3'd6: font_row = 8'b01100110;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h59: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01100110;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b01100110;
                    3'd3: font_row = 8'b00111100;
                    3'd4: font_row = 8'b00011000;
                    3'd5: font_row = 8'b00011000;
                    3'd6: font_row = 8'b00111100;
                    default: font_row = 8'b00000000;
                endcase
            end
            7'h5A: begin
                case (glyph_row)
                    3'd0: font_row = 8'b01111110;
                    3'd1: font_row = 8'b00000110;
                    3'd2: font_row = 8'b00001100;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00110000;
                    3'd5: font_row = 8'b01100000;
                    3'd6: font_row = 8'b01111110;
                    default: font_row = 8'b00000000;
                endcase
            end
            default: begin
                case (glyph_row)
                    3'd0: font_row = 8'b00111100;
                    3'd1: font_row = 8'b01100110;
                    3'd2: font_row = 8'b00001100;
                    3'd3: font_row = 8'b00011000;
                    3'd4: font_row = 8'b00000000;
                    3'd5: font_row = 8'b00011000;
                    3'd6: font_row = 8'b00000000;
                    default: font_row = 8'b00000000;
                endcase
            end
        endcase
    end

endmodule
