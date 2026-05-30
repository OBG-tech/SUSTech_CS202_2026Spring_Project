`timescale 1ns / 1ps

module ClockDivider #(
    parameter integer period = 4
)(
    input  wire clk,
    input  wire rst_n,
    output reg  clk_out
);
    localparam integer HALF_PERIOD = (period < 2) ? 1 : (period / 2);
    localparam integer CNT_WIDTH = (HALF_PERIOD <= 1) ? 1 : $clog2(HALF_PERIOD);

    reg [CNT_WIDTH-1:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt     <= {CNT_WIDTH{1'b0}};
            clk_out <= 1'b0;
        end else if (cnt == HALF_PERIOD - 1) begin
            cnt     <= {CNT_WIDTH{1'b0}};
            clk_out <= ~clk_out;
        end else begin
            cnt <= cnt + 1'b1;
        end
    end
endmodule
