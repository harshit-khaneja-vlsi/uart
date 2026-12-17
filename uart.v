// UART TX/RX, 8N1 + optional parity, 16x oversampling RX,
// baud generator from CLK_FREQ/BAUD. Framing + parity error flags.
`timescale 1ns/1ps
module uart #(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD     = 115200,
    parameter PARITY   = 1        // 0=none, 1=even
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output reg        tx,
    output reg        tx_busy,
    input  wire       rx,
    output reg  [7:0] rx_data,
    output reg        rx_valid,
    output reg        parity_err,
    output reg        framing_err
);
    localparam DIV = CLK_FREQ / BAUD;          // cycles per bit
    localparam DIV16 = DIV / 16;               // cycles per oversample tick

    // ---------- TX ----------
    reg [15:0] tx_cnt;
    reg [3:0]  tx_bit;                          // 0=start,1..8=data,9=parity/stop,10=stop
    reg [9:0]  tx_shift;
    wire tx_parity = ^tx_data;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx <= 1; tx_busy <= 0; tx_cnt <= 0; tx_bit <= 0; tx_shift <= 0;
        end else if (!tx_busy) begin
            tx <= 1;
            if (tx_start) begin
                tx_busy  <= 1;
                tx_shift <= PARITY ? {1'b1, tx_parity, tx_data}
                                   : {1'b1, 1'b1, tx_data};
                tx_bit <= 0; tx_cnt <= 0; tx <= 0; // start bit
            end
        end else if (tx_cnt == DIV-1) begin
            tx_cnt <= 0;
            tx_bit <= tx_bit + 1;
            if (tx_bit == 10) begin tx_busy <= 0; tx <= 1; end
            else begin tx <= tx_shift[0]; tx_shift <= {1'b1, tx_shift[9:1]}; end
        end else tx_cnt <= tx_cnt + 1;
    end

    // ---------- RX (16x oversample, majority sample at ticks 7,8,9) ----------
    reg rx_sync1, rx_sync2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin rx_sync1<=1; rx_sync2<=1; end
        else begin rx_sync1<=rx; rx_sync2<=rx_sync1; end
    end
    reg [15:0] rx_cnt;
    reg [3:0]  rx_tick, rx_bit;
    reg        rx_active;
    reg [7:0]  rx_shift;
    reg        rx_parity_bit;
    reg [1:0]  votes;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_active<=0; rx_cnt<=0; rx_tick<=0; rx_bit<=0; rx_data<=0;
            rx_valid<=0; parity_err<=0; framing_err<=0; rx_shift<=0;
            rx_parity_bit<=0; votes<=0;
        end else begin
            rx_valid <= 0;
            if (!rx_active) begin
                if (!rx_sync2) begin           // start-bit falling edge
                    rx_active<=1; rx_cnt<=0; rx_tick<=0; rx_bit<=0; votes<=0;
                    parity_err<=0; framing_err<=0;
                end
            end else if (rx_cnt == DIV16-1) begin
                rx_cnt <= 0;
                if (rx_tick==7 || rx_tick==8 || rx_tick==9)
                    votes <= votes + (rx_sync2 ? 1 : 0);
                if (rx_tick == 15) begin
                    rx_tick <= 0; votes <= 0;
                    if (rx_bit==0) begin       // start bit must be 0
                        if (votes >= 2) rx_active <= 0; // false start
                        rx_bit <= 1;
                    end else if (rx_bit>=1 && rx_bit<=8) begin
                        rx_shift[rx_bit-1] <= (votes >= 2);
                        rx_bit <= rx_bit + 1;
                    end else if (rx_bit==9 && PARITY) begin
                        rx_parity_bit <= (votes >= 2);
                        rx_bit <= 10;
                    end else begin             // stop bit must be 1
                        rx_active <= 0;
                        rx_data   <= rx_shift;
                        framing_err <= (votes < 2);
                        parity_err  <= PARITY && (rx_parity_bit != (^rx_shift));
                        rx_valid  <= (votes >= 2);
                    end
                end else rx_tick <= rx_tick + 1;
            end else rx_cnt <= rx_cnt + 1;
        end
    end
endmodule
