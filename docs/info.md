<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

`apb_uart` is a full-duplex UART (5 to 8 data bits, optional parity, 1 or 2 stop bits, fractional baud generator) with `rts_n`/`cts_n` hardware flow control and one character of buffering per direction. It has an APB4 register interface: TXDATA, RXDATA, CFG, CTRL, STAT, BAUD and IER.

A Tiny Tapeout tile has too few pins for APB, so `spi2apb` turns each 56-bit SPI frame (mode 0, MSB first) into one APB transaction. Byte 0 is the command: bit 7 = write, bits 3:0 = register index. Byte 1 is a turnaround byte. Bytes 2 to 5 carry the 32-bit data, and byte 6 returns the status (`cmd_err`, `pslverr`). The full specification is in `docs/specs/APB_UART_Specification.md`.

## How to test

Run `clk` at 25 MHz and keep `f_SCLK` at or below `clk/10`. Example: write CFG = 0x03 (8N1), BAUD = 0x900D (115 200 baud), TXDATA = 0x41, then CTRL = 0x01. The UART sends `A` on `tx` while `cts_n = 0`. `tx_done` and `irq` (if IER bit 0 is set) rise at the end of the frame.

## External hardware

An RP2040 (the Tiny Tapeout demo board) acts as the SPI master. A USB-UART adapter connects to `rx`/`tx`/`cts_n`/`rts_n`.
