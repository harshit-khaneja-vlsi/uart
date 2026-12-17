// Simple baud tick generator.
// Gives one tick pulse after every DIV clock cycles.
// clr restarts the count, I use it when a new frame starts so
// timing starts from the start bit, not from some random point.
`timescale 1ns/1ps
module baud_gen #(
    parameter DIV = 434
)(
    input  wire clk,
    input  wire rst_n,
    input  wire en,
    input  wire clr,
    output wire tick
);
    reg [15:0] cnt;
    assign tick = en && (cnt == DIV-1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)     cnt <= 0;
        else if (clr)   cnt <= 0;
        else if (tick)  cnt <= 0;
        else if (en)    cnt <= cnt + 1;
    end
endmodule
