sim:
	iverilog -g2012 -o /tmp/uart.vvp rtl/*.v tb/tb_uart.v && vvp /tmp/uart.vvp
