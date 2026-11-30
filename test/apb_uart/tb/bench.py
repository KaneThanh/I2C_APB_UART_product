"""25 MHz APB master, port assertions and shared public-test sequences."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, Lock, RisingEdge, Timer
from cocotb.utils import get_sim_time

from .model import (BAUD, CFG, CTRL, FRAME_ERR, MASK, Model, PARITY_ERR, RXDATA,
                    RX_DIS, RX_DONE, RX_FLAGS, STAT, TXDATA, TX_DONE)
from .uart import BAUD_WORD, Format, Peer, delay, ns


class Bench:
    def __init__(self, dut):
        self.d = dut
        self.model = Model()
        self.peer = Peer(dut)
        self.lock = Lock()
        self.access = None
        self.after_edge = None
        self.first_edge_ps = None
        dut.presetn.value = 0
        dut.rx.value = 1
        dut.cts_n.value = 0
        for name in ("psel", "penable", "paddr", "pwrite", "pwdata", "pstrb"):
            getattr(dut, name).value = 0
        Clock(dut.pclk, 40, unit="ns").start(start_high=False)
        cocotb.start_soon(self.monitor())
        cocotb.start_soon(self.peer.capture())

    async def reset(self):
        await ClockCycles(self.d.pclk, 3)
        await FallingEdge(self.d.pclk)
        self.d.presetn.value = 1

    async def monitor(self):
        d = self.d
        previous_select = False
        setup = None
        reset = True
        soft = 0
        while True:
            await RisingEdge(d.pclk)
            if self.first_edge_ps is None:
                self.first_edge_ps = get_sim_time(unit="ps")
            assert d.pready.value == 1, "ap_pready_const"
            selected = bool(d.psel.value)
            enabled = bool(d.penable.value)
            if not d.presetn.value:
                assert d.pslverr.value == 0, "ap_pslverr_zero_in_reset"
                setup, soft, reset = None, 0, True
            else:
                if reset:
                    assert (d.tx.value, d.rts_n.value, d.irq.value) == (1, 1, 0), "ap_reset_outputs"
                    reset = False
                if d.pslverr.value == 1:
                    assert selected and enabled, "ap_pslverr_only_access"
                if enabled:
                    assert selected and previous_select, "ap_penable_after_psel"
                if setup is not None or selected:
                    payload = (d.paddr.value, d.pwrite.value, d.pwdata.value, d.pstrb.value)
                if setup is not None:
                    assert selected, "ap_psel_hold"
                    assert payload == setup, "ap_stable_in_access"
                setup = payload if selected and not enabled else None
                wr_soft = False
                if selected and enabled:
                    addr, write, data, strb = map(int, payload)
                    assert d.prdata.value.is_resolvable, "ap_prdata_known"
                    if addr == STAT and not write and not soft:
                        assert d.rts_n.value == int(bool(int(d.prdata.value) & (RX_DIS | RX_DONE))), "ap_rts_eq"
                    wr_soft = addr == CTRL and write and strb & 2 and data & 0x100
                soft = ((soft << 1) | bool(wr_soft)) & 3
            previous_select = selected

    async def transfer(self, addr, write, data, strb, err):
        d = self.d
        async with self.lock:
            # Drive just after sampling to avoid racing the DUT at the clock edge.
            # Reuse a preceding access edge for a back-to-back setup.
            if get_sim_time() != self.after_edge:
                now_ps = get_sim_time(unit="ps")
                if self.first_edge_ps is None or (now_ps - self.first_edge_ps) % 40_000 != 0:
                    await RisingEdge(d.pclk)
                await Timer(1, unit="ps")
            d.psel.value = 1
            d.penable.value = 0
            d.paddr.value = addr
            d.pwrite.value = write
            d.pstrb.value = strb
            d.pwdata.value = data
            await RisingEdge(d.pclk)
            await Timer(1, unit="ps")
            d.penable.value = 1
            await RisingEdge(d.pclk)
            self.access = ns()
            assert d.pready.value == 1, f"pready address {addr:#05x}"
            assert d.pslverr.value == err, (
                f"pslverr={d.pslverr.value}, expected {err}, addr={addr:#05x} "
                f"write={write} data={data:#x} strb={strb:#x}, "
                f"model error code={self.model.error(addr, write, data, strb)}")
            result = int(d.prdata.value)
            await Timer(1, unit="ps")
            self.after_edge = get_sim_time()
            d.psel.value = d.penable.value = 0
            if not err:
                if write and addr in MASK:
                    self.model.words[addr] = self.model.merged(addr, data, strb)
                if not write and addr == STAT:
                    self.model.stat = result
            return result

    async def wr(self, addr, data, strb=15, err=0):
        await self.transfer(addr, 1, data, strb, err)

    async def rd(self, addr, err=0):
        return await self.transfer(addr, 0, 0, 0, err)

    async def expect(self, addr, expected, err=0):
        got = await self.rd(addr, err)
        assert got == expected, f"read {addr:#05x} = {got:#x}, expected {expected:#x}"

    async def check_model(self):
        for addr, expected in self.model.words.items():
            await self.expect(addr, expected)

    async def setup(self, fmt=Format(), baud=115200):
        await self.wr(BAUD, BAUD_WORD[baud])
        await self.wr(CFG, fmt.word)
        self.peer.configure(fmt, baud)

    async def tx(self, data):
        await self.wr(TXDATA, data)
        await self.wr(CTRL, 1)

    async def wait_stat(self, flag, timeout):
        deadline = ns() + timeout
        while True:
            stat = await self.rd(STAT)
            if stat & flag:
                return stat
            assert ns() <= deadline, f"STAT {stat:#x} waiting for bit mask {flag:#x}"

    async def tx_check(self, data):
        await self.tx(data)
        await self.wait_stat(TX_DONE, 3 * self.peer.duration + 10000)
        await self.peer.check_frame(data, 2 * self.peer.duration)

    async def rx_check(self, data, par=False, stop1=False, stop2=False):
        fmt = self.peer.fmt
        expected = RX_DONE
        if par and fmt.parity != "N":
            expected |= PARITY_ERR
        if stop1 or (stop2 and fmt.stops == 2):
            expected |= FRAME_ERR
        await self.peer.send(data, par, stop1, stop2, gap=1)
        stat = await self.wait_stat(RX_DONE, self.peer.duration + 10000)
        got = await self.rd(RXDATA)
        assert (got & 0xff, stat & RX_FLAGS) == (fmt.mask(data), expected), (
            f"RXDATA={got:#x} STAT={stat:#x}, expected data={fmt.mask(data):#x} flags={expected:#x}")
        assert not (await self.rd(STAT)) & RX_FLAGS, "RX flags after RXDATA read"

    async def settled(self, cycles=2):
        await ClockCycles(self.d.pclk, cycles)
        await delay(1)
