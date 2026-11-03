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

# ---------------------------------------------------------------- traceability
# Every part gets a Trace field: tests, requirements, and the sim or report it came from.
# The same table goes to hardware/traceability.csv.
import re  # noqa: E402
TRACE = [  # (ref pattern, group, tests, requirements, source)
    (r'^J[1-4]01$', 'antenna input SMA', 'T7 T10', 'R20', 'midterm report, signal path'),
    (r'^C[1-4]0[1-7]$', 'DC block, 100 pF', 'T3 T7', 'R7', 'SKY13587 data sheet: all RF pins DC blocked'),
    (r'^U[1-4]0[1-4]$', 'SKY13587 SPDT switch', 'T3 T6 T10', 'R2 R5 R15', 'phase-shifter-states-matched.csv; hardware proposal'),
    (r'^TL[1-4]0[1245]$', 'reference or delay line', 'T3 T10', 'R2 R3 R6', 'phase_shifter_matching.m; phase-shifter-states-matched.csv'),
    (r'^TL[1-4]03$', 'joint between stages', 'T3', 'R6', 'phase_shifter_matching.m'),
    (r'^TL[1-4]06$', 'equal feed to combiner', 'T7 T10', 'R8', 'calibration sims: ura-channel-errors-doa.csv'),
    (r'^C[1-49]3[1-8]$', '33 pF control bypass', 'T6', 'R15 R17', 'SKY13587 evaluation board'),
    (r'^(TL|R)80[1-8]$', 'Wilkinson combiner', 'T4 T7', 'R7 R9', 'wilkinson_combiner.m; wilkinson-combiner.csv'),
    (r'^C70[1256]$|^J70[23]$', 'stage test link and SMA', 'T7 T8', 'R7 R13', 'test-plan.md'),
    (r'^U701$|^L70[12]$|^C70[34]$|^R701$', 'PMA3-83LN+ amplifier and bias', 'T5 T8', 'R13 R14 R22', 'board_candidates.m; PMA3-83LN+ data sheet Fig. 1'),
    (r'^FL701$', 'bandpass filter', 'T2 T10', 'R10 R11', 'bandpass_filter.m; bandpass-filter-em.csv'),
    (r'^J704$|^J602$', 'detector connection', 'T9 T10', 'R12', 'AD8318 data sheet'),
    (r'^J601$', 'control header to Nucleo', 'T6 T10', 'R15 R16', 'firmware/README.md'),
    (r'^C501$|^D501$|^R501$|^TP50[12]$', 'power', 'T5', 'R22', 'PMA3-83LN+ data sheet'),
    (r'^(J|C|U|TL)9[0-3][0-9]$', 'phase shifter coupon', 'T3', 'R2 R3 R5 R6', 'phase-shifter-states-matched.csv'),
    (r'^(J91[12]|FL911)$', 'filter coupon', 'T2', 'R10 R11', 'bandpass-filter-em.csv'),
    (r'^(J92[12]|TL921)$', 'thru line coupon', 'T1', 'R18 R20', 'phase-shifter-lines.csv'),
    (r'^(J93[1-3]|TL93[12]|R931)$', 'Wilkinson coupon', 'T4', 'R9', 'wilkinson-combiner.csv'),
]
rows = []
for p_ in s.parts:
    if p_.ref.startswith('#'):
        continue
    hit = None
    for pat, group, tests, reqs, src in TRACE:
        if re.match(pat, p_.ref):
            hit = (group, tests, reqs, src)
    if hit is None and re.match(r'^(J9[1-3]|FL9|TL92|TL93|R93)', p_.ref) is None:
        raise SystemExit('no trace for ' + p_.ref)
    p_.fields['Trace'] = f'{hit[1]} | {hit[2]} | {hit[3]}'
    rows.append((p_.ref, p_.value, hit[0], hit[1], hit[2], hit[3]))
with open(os.path.join(REPO, 'hardware', 'traceability.csv'), 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['ref', 'value', 'what', 'tests', 'requirements', 'source'])
    w.writerows(sorted(rows))

# visible tag under each section title
TAGS = {'Channel': 'Tests T3 T6 T7 T10. Reqs R2 R3 R5 R6 R7 R15. Sims: phase_shifter_matching.m.',
        'Test coupon 9': 'Test T3. Reqs R2 R3 R5 R6. Sims: phase-shifter-states-matched.csv.',
        'Combiner': 'Tests T4 T7. Reqs R7 R9. Sims: wilkinson_combiner.m.',
        'Amplifier': 'Tests T2 T5 T8. Reqs R10 to R14. Sims: board_candidates.m, bandpass_filter.m.',
        'Control': 'Tests T6 T9 T10. Reqs R12 R15 R16. Firmware: firmware/README.md.',
        'Power': 'Test T5. Req R22.',
        'Test coupons': 'Tests T1 T2 T4. Reqs R9 R10 R11 R18 R20.'}
for (txt, x, y, size, bold) in list(s.texts):
    if bold and size == 2.0:
        for k, tag in TAGS.items():
            if txt.startswith(k):
                s.text(tag + ' See hardware/test-plan.md.', x, y + 3.81, 1.0)

out = os.path.join(HERE, 'receive-board.kicad_sch')
s.write(out)
print('wrote', out, len(s.parts), 'parts')
