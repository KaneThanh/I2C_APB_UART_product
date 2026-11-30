"""Register mirror and the instructor's E1–E5 priority order."""
TXDATA, RXDATA, CFG, CTRL, STAT, BAUD, IER = range(0, 28, 4)
TX_DONE, RX_DONE, PARITY_ERR, RX_BUSY, TX_DIS, RX_DIS, FRAME_ERR, OVERRUN = (1 << i for i in range(8))
RX_FLAGS = RX_DONE | PARITY_ERR | FRAME_ERR | OVERRUN
MASK = {TXDATA: 0xff, CFG: 0x7f, BAUD: 0xffff, IER: 7}


class Model:
    def __init__(self):
        self.words = {TXDATA: 0, CFG: 0, CTRL: 0, BAUD: 0x900d, IER: 0}
        self.stat = TX_DONE

    def merged(self, addr, data, strb):
        lanes = sum(0xff << (8*i) for i in range(4) if strb & (1 << i))
        return ((self.words[addr] & ~lanes) | (data & lanes)) & MASK[addr]

    def error(self, addr, write, data, strb):
        if addr not in range(0, 28, 4):
            return 1
        if not write:
            return 0
        if addr in (RXDATA, STAT):
            return 2
        if addr == CTRL and strb & 2 and data & 0x100:
            return 0
        if not self.stat & TX_DONE and strb & 1 and (addr == TXDATA or addr == CTRL and data & 1):
            return 3
        if not self.stat & TX_DONE or self.stat & RX_BUSY:
            if addr == CFG and strb & 1 or addr == BAUD and strb & 3:
                return 4
        if addr == BAUD and not self.merged(addr, data, strb) & 0xfff:
            return 5
        return 0
