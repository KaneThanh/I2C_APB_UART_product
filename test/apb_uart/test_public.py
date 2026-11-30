"""One port-level cocotb test per instructor public test."""
import random

import cocotb
from cocotb.triggers import FallingEdge, RisingEdge

from tb.bench import Bench
from tb.model import (BAUD, CFG, CTRL, FRAME_ERR, IER, Model, OVERRUN, PARITY_ERR,
                      RXDATA, RX_DONE, STAT, TXDATA, TX_DONE)
from tb.uart import Format, delay


async def start(dut):
    bench = Bench(dut)
    await bench.reset()
    return bench


@cocotb.test(timeout_time=100, timeout_unit="us")
async def test_p1_1(dut):
    Bench(dut)
    await delay(1)
    for _ in range(5):
        await FallingEdge(dut.pclk)
        assert (dut.tx.value, dut.rts_n.value, dut.irq.value, dut.pslverr.value, dut.pready.value) == (1, 1, 0, 0, 1)
    await FallingEdge(dut.pclk)
    dut.presetn.value = 1
    for i in range(5):
        await FallingEdge(dut.pclk)
        assert (dut.tx.value, dut.irq.value, dut.pslverr.value, dut.pready.value) == (1, 0, 0, 1)
        if i >= 1:
            assert dut.rts_n.value == 0


@cocotb.test(timeout_time=100, timeout_unit="us")
async def test_p1_2(dut):
    b = await start(dut)
    for addr, value in zip(range(0, 28, 4), (0, 0, 0, 0, 1, 0x900d, 0)):
        await b.expect(addr, value)


@cocotb.test(timeout_time=200, timeout_unit="us")
async def test_p1_3(dut):
    b = await start(dut)
    regs = (TXDATA, CFG, BAUD, IER)
    for addr in regs:
        for lane in range(4):
            value = random.getrandbits(32)
            if addr == BAUD:
                value = (value & ~0xf00) | 0x900
            await b.wr(addr, value, 1 << lane)
            await b.expect(addr, b.model.words[addr])
        await b.wr(addr, 0xffffffff)
        await b.expect(addr, b.model.words[addr])
    for addr in regs:
        await b.wr(addr, 0xffffffff, 0)
        await b.expect(addr, b.model.words[addr])
    await b.check_model()


@cocotb.test(timeout_time=200, timeout_unit="us")
async def test_p2_1(dut):
    b = await start(dut)
    for addr, data in ((TXDATA, 0x5a), (CFG, 0x7f), (BAUD, 0x8145), (IER, 0)):
        await b.wr(addr, data)
    for bad in (0x01c, 0xffc, 0x001, 0x006, 0x020, 0x800):
        await b.expect(bad, 0, err=1)
        await b.wr(bad, 0xffffffff, err=1)
    await b.check_model()
    await b.expect(STAT, 0x31)
    await b.expect(RXDATA, 0)


@cocotb.test(timeout_time=20833333, timeout_unit="ns")
async def test_p2_2(dut):
    b = await start(dut)
    await b.setup(baud=2400)
    fr = b.peer.duration
    await b.tx(0x3c)
    assert not (await b.rd(STAT)) & TX_DONE
    await b.wr(TXDATA, 0x11, err=1)
    await b.expect(TXDATA, 0x3c)
    await b.wr(CTRL, 1, err=1)
    await b.wr(CTRL, 1, 0xe)
    await b.wr(CTRL, 0)
    await b.wr(CTRL, 2)
    await b.wait_stat(TX_DONE, 2 * fr)
    await b.peer.check_frame(0x3c, fr)
    await b.wr(TXDATA, 0x11)
    await b.expect(TXDATA, 0x11)
    await delay(fr)
    assert not b.peer.frames, "extra TX frame"


@cocotb.test(timeout_time=200, timeout_unit="us")
async def test_p2_3(dut):
    b = await start(dut)
    for value in (0, 0x1000, 0xf000, 0xffff0000):
        await b.wr(BAUD, value, err=1)
        await b.expect(BAUD, 0x900d)
    await b.wr(BAUD, 0, 1, err=1)
    await b.expect(BAUD, 0x900d)
    await b.wr(BAUD, 0x100)
    await b.wr(BAUD, 0, 1)
    await b.expect(BAUD, 0x100)
    await b.wr(BAUD, 1)
    await b.expect(BAUD, 1)
    await b.wr(BAUD, 0, 1, err=1)
    await b.expect(BAUD, 1)
    await b.wr(BAUD, 0x900d)
    await b.expect(BAUD, 0x900d)


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p3_1(dut):
    b = await start(dut)
    for parity in ("N", "E"):
        await b.setup(Format(parity=parity))
        for data in (0x55, 0xa3, 0):
            await b.tx_check(data)
    await delay(12 * b.peer.bit)
    assert not b.peer.frames, "extra TX frame"


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p3_2(dut):
    b = await start(dut)
    for stops in (1, 2):
        await b.setup(Format(stops=stops))
        await b.tx(0x55)
        assert not (await b.rd(STAT)) & TX_DONE
        await b.wait_stat(TX_DONE, 3 * b.peer.duration)
        observed = b.access
        end = await b.peer.check_frame(0x55, b.peer.duration)
        assert -80 <= observed - end <= 240, f"tx_done observed {observed-end:.1f} ns from nominal end"


async def mid_frame(b, data):
    tx = cocotb.start_soon(b.tx(data))
    await FallingEdge(b.d.tx)
    await delay(3.5 * b.peer.bit)
    await tx


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p3_3(dut):
    b = await start(dut)
    await b.setup()
    await mid_frame(b, 0xc3)
    dut.cts_n.value = 1
    fr = b.peer.duration
    await b.wait_stat(TX_DONE, 3 * fr)
    await b.peer.check_frame(0xc3, fr)
    assert dut.tx.value == 1
    await b.tx(0x3c)
    await delay(2 * fr)
    assert dut.tx.value == 1
    assert not b.peer.frames, "TX frame while CTS blocked"
    assert not (await b.rd(STAT)) & TX_DONE
    dut.cts_n.value = 0
    await b.wait_stat(TX_DONE, 3 * fr)
    await b.peer.check_frame(0x3c, fr)


@cocotb.test(timeout_time=20, timeout_unit="ms")
async def test_p3_4(dut):
    b = await start(dut)
    await b.setup(baud=9600)
    await mid_frame(b, 0x55)
    await b.wr(CTRL, 0x100)
    await b.settled()
    assert dut.tx.value == 1
    b.model = Model()
    for addr, data in ((STAT, 1), (BAUD, 0x900d), (CFG, 0)):
        await b.expect(addr, data)
    await delay(b.peer.duration)
    b.peer.frames.clear()
    await b.setup()
    await b.tx_check(0xa5)


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p4_1(dut):
    b = await start(dut)
    for _ in range(8):
        index = random.randrange(24)
        fmt = Format(5 + index // 6, 1 + index % 2, "NOE"[index // 2 % 3])
        await b.setup(fmt)
        await b.rx_check(random.getrandbits(8))


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p4_2(dut):
    b = await start(dut)
    await b.setup()
    for width in (0.30, 0.39):
        dut.rx.value = 0
        await delay(width * b.peer.bit)
        dut.rx.value = 1
        await delay(2 * b.peer.bit)
        await b.expect(STAT, 1)
        await delay(10 * b.peer.bit)
        await b.expect(STAT, 1)
    await b.rx_check(0x5a)


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p4_3(dut):
    b = await start(dut)
    for parity in ("E", "O"):
        await b.setup(Format(parity=parity))
        await b.rx_check(random.getrandbits(8), par=True)
        await b.rx_check(random.getrandbits(8))


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p4_4(dut):
    b = await start(dut)
    await b.setup()
    await b.rx_check(0x96, stop1=True)
    await b.rx_check(0x69)
    await b.setup(Format(stops=2))
    await b.rx_check(0x3c, stop2=True)
    await b.rx_check(0xc3)
    await b.rx_check(0x81, stop1=True, stop2=True)
    await b.rx_check(0x7e)


async def check_overrun(b, first, second, check_errors=False):
    await b.peer.send(first)
    await b.peer.send(second)
    await delay(b.peer.bit)
    stat = await b.rd(STAT)
    flags = RX_DONE | OVERRUN
    assert stat & flags == flags, f"Missing overrun or rx_done: STAT={stat:#x}"
    if check_errors:
        assert not stat & (PARITY_ERR | FRAME_ERR), f"Unexpected RX error: STAT={stat:#x}"
    await b.expect(RXDATA, first)
    assert not (await b.rd(STAT)) & flags


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p4_5(dut):
    b = await start(dut)
    await b.setup(Format(parity="E"))
    await b.peer.send(0x5a, par=True)
    stat = await b.wait_stat(RX_DONE, 10 * b.peer.bit)
    assert stat & PARITY_ERR
    await b.expect(RXDATA, 0x5a)
    assert not (await b.rd(STAT)) & (RX_DONE | PARITY_ERR)
    await b.setup()
    await b.peer.send(0xa5, stop1=True)
    await delay(b.peer.bit)
    stat = await b.wait_stat(RX_DONE, b.peer.duration)
    assert stat & FRAME_ERR
    await b.expect(RXDATA, 0xa5)
    assert not (await b.rd(STAT)) & (RX_DONE | FRAME_ERR)
    await check_overrun(b, 0x11, 0x22)


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p5_1(dut):
    b = await start(dut)
    await b.setup()
    await check_overrun(b, 0xd1, 0xd2, check_errors=True)
    await b.rx_check(0xd3)


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p5_2(dut):
    b = await start(dut)
    await FallingEdge(dut.pclk)
    assert dut.rts_n.value == 0
    await b.setup()
    await b.peer.send(0x4b)
    await b.wait_stat(RX_DONE, b.peer.duration)
    await delay(1)
    assert dut.rts_n.value == 1
    await b.expect(RXDATA, 0x4b)
    await b.settled()
    assert dut.rts_n.value == 0


@cocotb.test(timeout_time=20, timeout_unit="ms")
async def test_p6_1(dut):
    b = await start(dut)
    await b.setup(baud=9600)
    await b.wr(IER, 1)
    await b.settled()
    assert dut.irq.value == 1
    await b.tx(0x33)
    await b.settled()
    assert dut.irq.value == 0
    await b.wait_stat(TX_DONE, 3 * b.peer.duration)
    await b.settled()
    assert dut.irq.value == 1
    await b.peer.check_frame(0x33, b.peer.duration)
    await b.wr(IER, 0)
    await b.settled()
    assert dut.irq.value == 0


@cocotb.test(timeout_time=5, timeout_unit="ms")
async def test_p6_2(dut):
    b = await start(dut)
    for addr, data in ((CFG, 0x1a), (BAUD, 0x8145), (IER, 7), (TXDATA, 0xa5)):
        await b.wr(addr, data)
    await b.settled()
    assert dut.irq.value == 1
    assert dut.rts_n.value == 0
    await b.wr(CTRL, 0x100)
    await delay(1)
    r1 = dut.rts_n.value
    await b.settled(1)
    assert r1 == 1 or dut.rts_n.value == 1, "RTS low at both soft reset samples"
    await RisingEdge(dut.pclk)
    b.model = Model()
    await b.check_model()
    await b.expect(STAT, 1)
    await delay(1)
    assert (dut.irq.value, dut.tx.value, dut.rts_n.value) == (0, 1, 0)
    await b.setup()
    await b.tx_check(0x5c)


@cocotb.test(timeout_time=60, timeout_unit="ms")
async def test_p7_1(dut):
    b = await start(dut)
    await b.setup()

    async def transmit():
        for _ in range(100):
            await b.tx_check(random.getrandbits(8))

    tx = cocotb.start_soon(transmit())
    for _ in range(100):
        data = random.getrandbits(8)
        if dut.rts_n.value != 0:
            await FallingEdge(dut.rts_n)
        await b.rx_check(data)
    await tx
    await delay(12 * b.peer.bit)
    assert not b.peer.frames, "extra TX frame after 100 duplex transfers"
