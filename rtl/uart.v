// UART top module. Just connects TX and RX.
// Both have their own baud_gen inside.
`timescale 1ns/1ps
module uart #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD     = 115200,
    parameter PARITY   = 1        // 0 = no parity, 1 = even parity
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output wire       tx,
    output wire       tx_busy,
    input  wire       rx,
    output wire [7:0] rx_data,
    output wire       rx_valid,
    output wire       parity_err,
    output wire       framing_err
);
    uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD), .PARITY(PARITY)) u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy));

    uart_rx #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD), .PARITY(PARITY)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx(rx), .rx_data(rx_data),
        .rx_valid(rx_valid), .parity_err(parity_err),
        .framing_err(framing_err));
endmodule
