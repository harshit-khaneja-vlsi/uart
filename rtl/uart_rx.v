// UART receiver with 16x oversampling.
// Instead of sampling once in the middle, I sample at ticks 7,8,9
// and take majority. Small noise on one sample won't break it.
`timescale 1ns/1ps
module uart_rx #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD     = 115200,
    parameter PARITY   = 1
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx,
    output reg  [7:0] rx_data,
    output reg        rx_valid,
    output reg        parity_err,
    output reg        framing_err
);
    localparam DIV   = CLK_FREQ / BAUD;
    localparam DIV16 = DIV / 16;        // cycles per oversample tick

    // rx pin is async, so sync it first with 2 flops
    reg rx_sync1, rx_sync2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin rx_sync1 <= 1; rx_sync2 <= 1; end
        else begin rx_sync1 <= rx; rx_sync2 <= rx_sync1; end
    end

    reg [3:0] rx_tick, rx_bit;
    reg       rx_active;
    reg [7:0] rx_shift;
    reg       rx_parity_bit;
    reg [1:0] votes;
    wire      sample_tick;

    baud_gen #(.DIV(DIV16)) u_baud (
        .clk(clk), .rst_n(rst_n),
        .en(rx_active), .clr(!rx_active && !rx_sync2), .tick(sample_tick));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_active <= 0; rx_tick <= 0; rx_bit <= 0; rx_data <= 0;
            rx_valid <= 0; parity_err <= 0; framing_err <= 0;
            rx_shift <= 0; rx_parity_bit <= 0; votes <= 0;
        end else begin
            rx_valid <= 0;
            if (!rx_active) begin
                if (!rx_sync2) begin    // start bit came
                    rx_active <= 1; rx_tick <= 0; rx_bit <= 0; votes <= 0;
                    parity_err <= 0; framing_err <= 0;
                end
            end else if (sample_tick) begin
                if (rx_tick == 7 || rx_tick == 8 || rx_tick == 9)
                    votes <= votes + (rx_sync2 ? 1 : 0);

                if (rx_tick == 15) begin
                    rx_tick <= 0; votes <= 0;
                    if (rx_bit == 0) begin
                        if (votes >= 2) rx_active <= 0;  // false start, ignore
                        rx_bit <= 1;
                    end else if (rx_bit >= 1 && rx_bit <= 8) begin
                        rx_shift[rx_bit-1] <= (votes >= 2);
                        rx_bit <= rx_bit + 1;
                    end else if (rx_bit == 9 && PARITY) begin
                        rx_parity_bit <= (votes >= 2);
                        rx_bit <= 10;
                    end else begin      // stop bit, should be 1
                        rx_active   <= 0;
                        rx_data     <= rx_shift;
                        framing_err <= (votes < 2);
                        parity_err  <= PARITY && (rx_parity_bit != (^rx_shift));
                        rx_valid    <= (votes >= 2);
                    end
                end else begin
                    rx_tick <= rx_tick + 1;
                end
            end
        end
    end
endmodule
