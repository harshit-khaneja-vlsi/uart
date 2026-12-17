// UART transmitter.
// Frame: start(0), 8 data bits (LSB first), parity (optional), stop(1)
// tx_shift holds data+parity+stop, we just keep shifting it out.
`timescale 1ns/1ps
module uart_tx #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD     = 115200,
    parameter PARITY   = 1
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output reg        tx,
    output reg        tx_busy
);
    localparam DIV = CLK_FREQ / BAUD;   // clock cycles in one bit

    reg [3:0] tx_bit;                   // which bit we are sending
    reg [9:0] tx_shift;
    wire tx_parity = ^tx_data;          // even parity
    wire bit_tick;

    baud_gen #(.DIV(DIV)) u_baud (
        .clk(clk), .rst_n(rst_n),
        .en(tx_busy), .clr(!tx_busy && tx_start), .tick(bit_tick));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx <= 1; tx_busy <= 0; tx_bit <= 0; tx_shift <= 0;
        end else if (!tx_busy) begin
            tx <= 1;                    // line stays high when idle
            if (tx_start) begin
                tx_busy  <= 1;
                tx_shift <= PARITY ? {1'b1, tx_parity, tx_data}
                                   : {1'b1, 1'b1, tx_data};
                tx_bit <= 0;
                tx <= 0;                // start bit
            end
        end else if (bit_tick) begin
            tx_bit <= tx_bit + 1;
            if (tx_bit == 10) begin
                tx_busy <= 0; tx <= 1;  // frame done
            end else begin
                tx <= tx_shift[0];
                tx_shift <= {1'b1, tx_shift[9:1]};
            end
        end
    end
endmodule
