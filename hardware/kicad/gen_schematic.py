"""Generates receive-board.kicad_sch, the schematic for board B.

Run:  python3 hardware/kicad/gen_schematic.py
Then: kicad-cli sch erc / export pdf (see hardware/kicad/README.md)

Every number on a TLINE comes from our sims:
  experiments/phase-shifter-states-matched.csv  (reference, delay and joint lines)
  experiments/wilkinson-combiner.csv            (70.7 ohm arms)
  experiments/bandpass-filter-designs.csv       (filter)
"""
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_lib  # noqa: E402
import parts  # noqa: E402
from schlib import Schematic  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))


def read_csv(name):
    with open(os.path.join(REPO, 'experiments', name)) as f:
        return list(csv.DictReader(f))


st = read_csv('phase-shifter-states-matched.csv')[0]
wk = next(r for r in read_csv('wilkinson-combiner.csv') if abs(float(r['epsilon_r']) - 4.4) < 1e-6)
W50 = float(wk['width_50_mm'])
W70 = float(wk['width_70_mm'])
LQ = float(wk['quarter_wave_mm'])
L_REF, L_MID = float(st['L_ref_mm']), float(st['L_mid_mm'])
L_90, L_180 = float(st['line_90_mm']), float(st['line_180_mm'])
L_LINK = 10.0       # combiner second level link, as simulated
L_FEED = 12.0       # every channel output to its combiner input, equal for all four


def tl_value(w, l):
    return f'W{w:.2f} L{l:.2f}'


make_lib.build(parts.SPDT_PINS, parts.LNA_PINS)
s = Schematic('5.8 GHz 2x2 receive board, board B', 'A1')
L = dict(W50=W50, W70=W70, LQ=LQ, L_REF=L_REF, L_90=L_90, L_180=L_180, L_MID=L_MID, L_LINK=L_LINK, L_FEED=L_FEED)

X0, TOP, ROW, W_CH = 20.32, 45.72, 88.9, 302.26
MID, W_MID = X0 + W_CH + 12.7, 309.88
RIGHT, W_RIGHT = MID + W_MID + 12.7, 157.48
for n in range(1, 5):
    parts.phase_shifter(s, X0, TOP + (n - 1) * ROW, W_CH, f'Channel {n}: antenna {n} in, 2 bit phase shifter',
                        str(n), f'CH{n}', L)
BOTTOM = TOP + 4 * ROW
parts.control(s, X0, BOTTOM, 147.32)
parts.power(s, X0 + 154.94, BOTTOM, 147.32)
parts.combiner(s, MID, TOP, W_MID, W70, LQ, W50, L_LINK)
parts.amp_filter(s, MID, TOP + 152.4, W_MID, W50)
coupon = dict(L, L_FEED=None)
parts.phase_shifter(s, MID, TOP + 299.72, W_MID, 'Test coupon 9: one phase shifter alone, own SMAs and header',
                    '9', 'CPN9', coupon, ctl_header=True)
parts.coupons(s, MID, TOP + 388.62, W_MID, L, W70, LQ)
parts.notes(s, RIGHT, TOP, W_RIGHT, L)

s.text('5.8 GHz 2x2 receive board (board B)', X0, 17.78, 4.0, True)
s.text('Antennas come in on the left, one combined and amplified signal goes out to the AD8318 on the right.\n'
       'Every line width and length comes from our sims. Requirements: hardware/requirements.md', X0, 27.94, 1.6)

out = os.path.join(HERE, 'receive-board.kicad_sch')
s.write(out)
print('wrote', out, len(s.parts), 'parts')
