# UART

UART transmitter + receiver I made for practice. 8 data bits, even parity (can turn off by parameter), 1 stop bit.

## How I divided it

| File | What it does |
|---|---|
| `rtl/uart.v` | top module, connects TX and RX |
| `rtl/uart_tx.v` | sends start, data, parity, stop bit by bit |
| `rtl/uart_rx.v` | receives with 16x oversampling |
| `rtl/baud_gen.v` | gives tick after every DIV cycles |

```
tx_start, tx_data --> uart_tx --tx--> (wire) --rx--> uart_rx --> rx_data
```

Receiver side does 2-flop sync on rx line, finds start bit, then samples in the middle of each bit. I kept parity error as a separate flag, data still comes out even if parity is wrong.

## Run

```
make sim
```

Testbench: `tb/tb_uart.v` - loopback TX to RX, also checks parity error case and framing error case.

## Result

- Loopback + error cases checked
- Total checks: 108
- Errors: 0
