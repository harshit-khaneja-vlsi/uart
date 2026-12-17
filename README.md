# UART

UART transmitter + receiver I made for practice. 8 data bits,
even parity (can turn off by parameter), 1 stop bit.

## How I divided it

| File | What it does |
|---|---|
| `rtl/uart.v` | top module, connects TX and RX |
| `rtl/uart_tx.v` | sends start, data, parity, stop bit by bit |
| `rtl/uart_rx.v` | receives with 16x oversampling |
| `rtl/baud_gen.v` | gives tick after every DIV cycles |

```
 tx_start, tx_data --> uart_tx --tx--> (wire) --rx--> uart_rx --> rx_data
                            ^                            ^
                         baud_gen                     baud_gen
```

## Things I learnt

- Receiver does not know exactly when sender started, so sampling
  only once is risky. I sample 3 times near middle (ticks 7, 8, 9
  out of 16) and take majority vote.
- RX pin is async, so 2 flop synchroniser before using it.
- Parity error and framing error (stop bit not 1) are separate
  flags. Testbench sends wrong parity and wrong stop bit on purpose
  to check these flags actually work.
- Baud divider is just CLK_FREQ / BAUD. In TB I used smaller clock
  so simulation finishes fast, baud rate logic remains same.

## Run

    make sim

## Result (from sim.log)

| Metric | Value |
|---|---|
| Loopback bytes checked | 105 |
| Total checks (with error cases) | 108, 0 errors |
| Wrong parity / wrong stop detected | yes, both |
| One frame time in TB | 97,289 ns (11.2 bit periods) |
