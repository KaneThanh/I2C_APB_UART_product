# SPDX-License-Identifier: Apache-2.0
# Smoke test for tt_um_hust_apb_uart: one SPI write and one SPI read (spec 13.3).
# Runs on RTL (test.yaml) and on the gate-level netlist (gl_test job of gds.yaml).

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

HALF = 5  # pclk cycles per SCLK half period: f_SCLK = f_pclk/10 (REQ-SPI-03)
IER = 6


def pin(dut, cs_n, sclk, mosi):
    # ui_in: [0] rx = 1 (idle), [1] cts_n = 1, [2] spi_cs_n, [3] spi_sclk, [4] spi_mosi
    dut.ui_in.value = 0b11 | (cs_n << 2) | (sclk << 3) | (mosi << 4)


async def spi_frame(dut, write, idx, data=0):
    """Send one 56-bit frame; return (prdata, status byte)."""
    mosi = ((write << 7 | idx) << 48) | (data << 8)  # B0 cmd, B1 0, B2-B5 data, B6 0
    miso = 0
    pin(dut, 0, 0, 0)
    await ClockCycles(dut.clk, HALF)
    for i in range(55, -1, -1):
        bit = (mosi >> i) & 1
        pin(dut, 0, 0, bit)
        await ClockCycles(dut.clk, HALF)
        miso = (miso << 1) | int(dut.uo_out.value[2])  # MISO is stable before the rising edge
        pin(dut, 0, 1, bit)
        await ClockCycles(dut.clk, HALF)
    pin(dut, 0, 0, 0)
    await ClockCycles(dut.clk, HALF)
    pin(dut, 1, 0, 0)
    await ClockCycles(dut.clk, 4 * HALF)
    return (miso >> 8) & 0xFFFFFFFF, miso & 0xFF


@cocotb.test()
async def test_spi_ier(dut):
    cocotb.start_soon(Clock(dut.clk, 40, unit="ns").start())  # 25 MHz (REQ-GEN-01)
    dut.ena.value = 1
    dut.uio_in.value = 0
    pin(dut, 1, 0, 0)
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 10)

    assert int(dut.uo_out.value[3]) == 1, "tx_done should be 1 after reset"
    assert int(dut.uo_out.value[6]) == 0, "irq should be 0 after reset (IER = 0)"
    assert int(dut.uio_oe.value) == 0, "uio must stay inputs (REQ-TT-03)"

    _, status = await spi_frame(dut, 1, IER, 0x1)
    assert status == 0, f"write IER: status {status:#04x}"
    assert int(dut.uo_out.value[6]) == 1, "irq should rise: tx_done = 1 and tx_done_ie = 1"

    data, status = await spi_frame(dut, 0, IER)
    assert (data, status) == (0x1, 0), f"read IER: data {data:#x}, status {status:#04x}"
