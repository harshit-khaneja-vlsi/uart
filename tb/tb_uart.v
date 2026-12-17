// Loopback TB: TX->RX, directed + random bytes, error injection
// (bad parity / bad stop via bit-banged RX stimulus).
// Scaled clock: CLK 1.8432MHz / BAUD 115200 => DIV=16, DIV16=1.
`timescale 1ns/1ps
module tb_uart;
    reg clk=0, rst_n=0, tx_start=0;
    reg [7:0] tx_data=0;
    wire tx, tx_busy, rx_valid, parity_err, framing_err;
    wire [7:0] rx_data;
    reg rx_sel_loop=1, rx_bitbang=1;
    wire rx_in = rx_sel_loop ? tx : rx_bitbang;
    uart #(.CLK_FREQ(1843200), .BAUD(115200), .PARITY(1)) dut (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy), .rx(rx_in), .rx_data(rx_data),
        .rx_valid(rx_valid), .parity_err(parity_err),
        .framing_err(framing_err));
    always #271 clk = ~clk; // ~1.8432 MHz

    integer errors=0, checks=0, seed=32'h1234, i;
    integer t_start, latency_ns;
    reg [7:0] exp_byte;

    task send_check(input [7:0] b);
        begin
            exp_byte = b;
            wait (!tx_busy);
            @(negedge clk); tx_data=b; tx_start=1; t_start=$time;
            @(negedge clk); tx_start=0;
            wait (rx_valid || framing_err);
            latency_ns = $time - t_start;
            checks = checks + 1;
            if (rx_data !== exp_byte || parity_err || framing_err) begin
                errors=errors+1;
                $display("MISMATCH exp=%h got=%h perr=%0d ferr=%0d",
                         exp_byte, rx_data, parity_err, framing_err);
            end
            @(posedge clk);
        end
    endtask

    // Bit-bang one frame into RX; bit period = 16 clk cycles
    task bang_frame(input [7:0] b, input bad_parity, input bad_stop);
        integer k;
        begin
            rx_bitbang=0; repeat(16) @(posedge clk);          // start
            for (k=0;k<8;k=k+1) begin
                rx_bitbang=b[k]; repeat(16) @(posedge clk);
            end
            rx_bitbang=(^b)^bad_parity; repeat(16) @(posedge clk);
            rx_bitbang=!bad_stop; repeat(16) @(posedge clk);  // stop
            rx_bitbang=1; repeat(20) @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("uart.vcd"); $dumpvars(0, tb_uart);
        #1000 rst_n=1; #1000;
        send_check(8'h00); send_check(8'hFF); send_check(8'hA5);
        send_check(8'h55); send_check(8'h48); // 'H'
        for (i=0;i<100;i=i+1) send_check($random(seed));
        $display("LOOPBACK checks=%0d errors=%0d last_latency_ns=%0d bit_ns=%0d",
                 checks, errors, latency_ns, 16*542);
        // Error injection
        rx_sel_loop=0;
        bang_frame(8'h3C, 1, 0);
        checks=checks+1;
        if (!parity_err) begin errors=errors+1; $display("parity_err not flagged"); end
        bang_frame(8'h3C, 0, 1);
        checks=checks+1;
        if (!framing_err) begin errors=errors+1; $display("framing_err not flagged"); end
        bang_frame(8'h96, 0, 0);
        checks=checks+1;
        if (rx_data!==8'h96 || parity_err || framing_err) begin
            errors=errors+1; $display("clean bang frame failed got=%h",rx_data);
        end
        $display("RESULT checks=%0d errors=%0d", checks, errors);
        if (errors==0) $display("TEST PASSED"); else $display("TEST FAILED");
        $finish;
    end
    initial begin #50000000; $display("TIMEOUT"); $finish; end
endmodule
