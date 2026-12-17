# UART Transceiver
8N1 UART with optional even parity, baud generator
(`CLK_FREQ/BAUD`), 16x-oversampling receiver with 2-flop input
synchroniser and majority voting (samples at oversample ticks 7/8/9),
parity-error and framing-error flags, false-start rejection.

## Verification
Loopback TB (TX wired to RX): directed corner bytes + 100 random
bytes, then bit-banged frames injecting bad parity and bad stop bit.

## Run
    make sim        # Icarus Verilog

## Measured results (Icarus Verilog 12.0, see sim.log)
| Metric | Value |
|---|---|
| Loopback bytes checked | 105 (5 directed + 100 random) |
| Total checks incl. error injection | 108, 0 errors |
| Parity + framing errors correctly flagged | 2/2 injected |
| Frame latency (scaled 1.8432 MHz clk, 115200 baud) | 97,289 ns = 11.2 bit periods (11-bit frame: start+8 data+parity+stop) |
