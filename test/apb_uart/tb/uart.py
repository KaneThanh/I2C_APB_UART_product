"""Asynchronous external UART peer. All time measurements are in ns."""
from collections import deque
from dataclasses import dataclass

import cocotb
from cocotb.triggers import FallingEdge, Timer, ValueChange
from cocotb.utils import get_sim_time


def ns():
    return float(get_sim_time(unit="ns"))


def delay(ns_value):
    return Timer(ns_value, unit="ns", round_mode="round")


BAUD_WORD = dict(zip((2400, 4800, 9600, 19200, 38400, 57600, 115200, 230400, 460800, 921600),
                     (0x128B, 0x8145, 0xC0A2, 0x6051, 0xB028, 0x201B, 0x900D, 0xD006, 0x6003, 0xB001)))


@dataclass(frozen=True)
class Format:
    bits: int = 8
    stops: int = 1
    parity: str = "N"

    @property
    def word(self):
        return (self.bits - 5 | (self.stops - 1) << 2 |
                (self.parity != "N") << 3 | (self.parity == "E") << 4)

    @property
    def length(self):
        return 1 + self.bits + (self.parity != "N") + self.stops

    def mask(self, data):
        return data & ((1 << self.bits) - 1)

    def parity_bit(self, data):
        return (self.mask(data).bit_count() & 1) ^ (self.parity == "O")


class Peer:
    def __init__(self, dut):
        self.dut = dut
        self.frames = deque()
        self.configure(Format(), 115200)

    def configure(self, fmt, baud):
        self.fmt = fmt
        self.bit = 1e9 / baud

    @property
    def duration(self):
        return self.bit * self.fmt.length

    async def send(self, data, par=False, stop1=False, stop2=False, gap=0, delta=0):
        fmt = self.fmt
        bit = self.bit / (1 + delta)
        levels = [0] + [(data >> i) & 1 for i in range(fmt.bits)]
        if fmt.parity != "N":
            levels.append(fmt.parity_bit(data) ^ par)
        levels.extend([int(not stop1), int(not stop2)][:fmt.stops])
        for level in levels:
            self.dut.rx.value = level
            await delay(bit)
        self.dut.rx.value = 1
        if gap:
            await delay(bit * gap)

    async def capture(self):
        tx = self.dut.tx
        while True:
            await FallingEdge(tx)
            start = ns()
            fmt, bit = self.fmt, self.bit
            last = start

            async def watch_edges():
                nonlocal last
                while True:
                    await ValueChange(tx)
                    last = ns()

            watcher = cocotb.start_soon(watch_edges())
            await delay(bit / 2)
            levels = [int(tx.value)]
            for _ in range(fmt.length - 1):
                await delay(bit)
                levels.append(int(tx.value))
            watcher.cancel()
            self.frames.append((levels, last - start, start + fmt.length * bit))

    async def check_frame(self, data, timeout):
        deadline = ns() + timeout
        while not self.frames and ns() < deadline:
            await delay(200)
        assert self.frames, f"No TX frame for {data:#04x}"
        levels, elapsed, end = self.frames.popleft()
        fmt, bit = self.fmt, self.bit
        assert levels[0] == 0, "TX start midpoint high"
        got = sum(level << i for i, level in enumerate(levels[1:1 + fmt.bits]))
        assert got == fmt.mask(data), f"TX data {got:#04x}, expected {fmt.mask(data):#04x}"
        if fmt.parity != "N":
            assert levels[1 + fmt.bits] == fmt.parity_bit(got), "TX parity"
        assert all(levels[-fmt.stops:]), "TX stop midpoint low"
        k = int(elapsed / bit + 0.5)
        assert k and abs(elapsed - k * bit) <= 0.01 * k * bit + 40, (
            f"TX bit width: last edge {elapsed} ns after start, k={k}, nominal {bit} ns")
        return end
