"""The board, section by section. Called from gen_schematic.py.

Part facts (data sheets checked Nov 3, 2026):
  SKY13587-378LF  MLPD 1x1 mm, same pinout and land pattern as SKY13351-378LF.
                  1 OUTPUT1, 2 GND, 3 OUTPUT2, 4 VCTL2, 5 INPUT, 6 VCTL1.
                  VCTL1 high, VCTL2 low: INPUT to OUTPUT2. VCTL1 low, VCTL2 high: INPUT to OUTPUT1.
                  Every RF pin must be DC blocked (100 pF). 33 pF on each control pin.
  PMA3-83LN+      DQ1225 3x3 mm. 2 RF in, 8 RF out and +5 V through 39 nH, 18 nH from RF in
                  to ground, 100 pF out, 10 nF and 10 pF on the supply. Other pins not used;
                  Mini-Circuits grounds them on TB-830A+ except 11 and 12.
"""

# ---------------------------------------------------------------- switch
SPDT_URL = 'https://www.skyworksinc.com/-/media/SkyWorks/Documents/Products/2201-2300/SKY13587_378LF_203489D.pdf'
SPDT_FOOTPRINT = 'ride:SKY13587_378LF'   # KiCad's SKY13351 land pattern, checked against Fig. 12
#            num  name       x      y      angle type
SPDT_PINS = [('5', 'INPUT', -10.16, 0, 0, 'passive'),
             ('1', 'OUTPUT1', 10.16, 10.16, 180, 'passive'),
             ('3', 'OUTPUT2', 10.16, -10.16, 180, 'passive'),
             ('6', 'VCTL1', -5.08, -20.32, 90, 'input'),
             ('4', 'VCTL2', 0, -20.32, 90, 'input'),
             ('2', 'GND', 5.08, -20.32, 90, 'power_in')]
SPDT_COMMON = '5'
SPDT_REF = '1'      # OUTPUT1: reference line, picked when line b is high
SPDT_DLY = '3'      # OUTPUT2: delay line, picked when line a is high (firmware: a = delay)
SPDT_CTL = {'6': 'A', '4': 'B'}
# The second switch of each stage sits turned round on the board. Two same handed switches joined
# OUTPUT1 to OUTPUT1 and OUTPUT2 to OUTPUT2 would make the two lines cross, which a one layer RF
# route cannot do. So on the second switch the reference line lands on OUTPUT2 and the delay line on
# OUTPUT1, and its control pins swap too: line A high still picks the delay line on both switches.
SPDT_SWAP = {'1': '3', '3': '1'}
SPDT_CTL_2ND = {'6': 'B', '4': 'A'}
SPDT_GND = ['2']

# ---------------------------------------------------------------- amplifier
LNA_URL = 'https://www.minicircuits.com/pdfs/PMA3-83LN+.pdf'
LNA_FOOTPRINT = 'ride:MiniCircuits_DQ1225'   # case DQ1225 land pattern, see ride.pretty
# all ground pins stacked on one point, the two unused pins stacked on another
LNA_PINS = [('2', 'RF_IN', -7.62, 0, 0, 'input'),
            ('8', 'RF_OUT', 7.62, 0, 180, 'output')] + \
           [(n, 'GND', 0, -7.62, 90, 'power_in') for n in ['13', '1', '3', '4', '5', '6', '7', '9', '10']] + \
           [(n, 'NC', 0, 7.62, 270, 'no_connect') for n in ['11', '12']]
LNA_GROUNDED = ['1', '3', '4', '5', '6', '7', '9', '10']

DC_BLOCK = '100p'
C0402 = 'Capacitor_SMD:C_0402_1005Metric'
R0402 = 'Resistor_SMD:R_0402_1005Metric'
L0402 = 'Inductor_SMD:L_0402_1005Metric'
SMA = 'Connector_Coaxial:SMA_Amphenol_132289_EdgeMount'
TP = 'TestPoint:TestPoint_Pad_D1.5mm'


def _tl(s, ref, w, length, x, y):
    return s.add('ride:TLINE', ref, f'W{w:.2f} L{length:.2f}', x, y, footprint=f'ride:TL_W{w:.2f}_L{length:.2f}',
                 in_bom=False, fields={'Width_mm': f'{w:.3f}', 'Length_mm': f'{length:.2f}'})


def _cap_h(s, ref, value, x, y, dnp=False):
    return s.add('Device:C', ref, value, x, y, rot=90, footprint=C0402, dnp=dnp,
                 fields={'ref_at': (x, y - 5.08), 'val_at': (x, y + 5.08)})


def _cap_v(s, ref, value, x, y):
    return s.add('Device:C', ref, value, x, y, footprint=C0402, fields={'ref_at': (x + 3.81, y - 1.27),
                                                                        'val_at': (x + 3.81, y + 1.27), 'left': True})


def phase_shifter(s, x0, top, width, title, refs, nets, L, ctl_header=None):
    """SMA in, then 2 bit shifter, then a DC block. refs/nets: prefixes like '1', 'CH1'.
    L: dict of W50, L_REF, L_90, L_180, L_MID, L_FEED (L_FEED None on a coupon)."""
    s.frame(x0, top, x0 + width, top + 83.82, title)
    s.text('33 pF on each control pin, placed at the switch named under it.', x0 + 152.4, top + 3.81, 1.27)
    yc = top + 29.21
    R, N, w = refs, nets, L['W50']
    j = s.add('Connector:Conn_Coaxial', f'J{R}01', 'SMA', x0 + 12.7, yc, footprint=SMA,
              fields={'ref_at': (x0 + 12.7, yc - 6.35), 'val_at': (x0 + 12.7, yc + 6.35)})
    s.gnd(j, 2)
    s.label(j, 1, f'{N}_IN')
    c_in = _cap_h(s, f'C{R}01', DC_BLOCK, x0 + 30.48, yc)
    s.label(c_in, 1, f'{N}_IN')
    xs = [x0 + 53.34, x0 + 109.22, x0 + 165.1, x0 + 220.98]
    sw = []
    for k, x in enumerate(xs):
        u = s.add('ride:SKY13587-378LF', f'U{R}0{k + 1}', 'SKY13587-378LF', x, yc, rot=180 if k % 2 else 0,
                  footprint=SPDT_FOOTPRINT, fields={'Datasheet': SPDT_URL,
                                                    'ref_at': (x, yc - 17.78), 'val_at': (x, yc - 15.24)})
        sw.append(u)
        stage = '90' if k < 2 else '180'
        for pin_, line in (SPDT_CTL_2ND if k % 2 else SPDT_CTL).items():
            s.label(u, pin_, f'{N}_{stage}{line}', stub=5.08)
        for g in SPDT_GND:
            s.gnd(u, g)
    s.wire(c_in.pin(2)[0], sw[0].pin(SPDT_COMMON)[0])
    # one DC block in every line between two switches, equal on both paths of a stage
    n_c = 2
    for (a, b, lens) in [(0, 1, (L['L_REF'], L['L_90'])), (2, 3, (L['L_REF'], L['L_180']))]:
        for port, length in zip((SPDT_REF, SPDT_DLY), lens):
            y = sw[a].pin(port)[0][1]
            c = _cap_h(s, f'C{R}{n_c:02d}', DC_BLOCK, xs[a] + 19.05, y)
            t = _tl(s, f'TL{R}{n_c - 1:02d}', w, length, xs[a] + 36.83, y)
            s.join(sw[a], port, c, 1)
            s.join(c, 2, t, 1)
            s.join(t, 2, sw[b], SPDT_SWAP[port])
            n_c += 1
        if a == 0:   # joint between the stages
            c = _cap_h(s, f'C{R}{n_c:02d}', DC_BLOCK, xs[1] + 19.05, yc)
            t = _tl(s, f'TL{R}{n_c - 1:02d}', w, L['L_MID'], xs[1] + 36.83, yc)
            s.join(sw[1], SPDT_COMMON, c, 1)
            s.join(c, 2, t, 1)
            s.join(t, 2, sw[2], SPDT_COMMON)
            n_c += 1
    c_out = _cap_h(s, f'C{R}{n_c:02d}', DC_BLOCK, xs[3] + 19.05, yc)
    s.join(sw[3], SPDT_COMMON, c_out, 1)
    if L.get('L_FEED'):
        t = _tl(s, f'TL{R}{n_c - 1:02d}', w, L['L_FEED'], xs[3] + 36.83, yc)
        s.join(c_out, 2, t, 1)
        s.label(t, 2, f'{N}_OUT')
    else:
        jo = s.add('Connector:Conn_Coaxial', f'J{R}02', 'SMA', xs[3] + 38.1, yc, mirror='y', footprint=SMA,
                   fields={'ref_at': (xs[3] + 38.1, yc - 6.35), 'val_at': (xs[3] + 38.1, yc + 6.35)})
        s.gnd(jo, 2)
        s.wire(c_out.pin(2)[0], jo.pin(1)[0])
    # 33 pF on every control pin, one per switch pin, in a row under the chain
    yb = yc + 38.1
    k = 0
    for u_i, u in enumerate(sw):
        stage = '90' if u_i < 2 else '180'
        side_a = 1 if u.pin('6')[0][0] > u.x else -1     # VCTL1 side, flips on mirrored switches
        for pin_, line in (SPDT_CTL_2ND if u_i % 2 else SPDT_CTL).items():
            x = u.x + 12.7 * (side_a if line == 'A' else -side_a)
            c = _cap_v(s, f'C{R}{30 + k + 1}', '33p', x, yb + 3.81)
            s.label(c, 1, f'{N}_{stage}{line}')
            s.gnd(c, 2)
            s.text(f'at {u.ref}', x + 3.81, yb + 7.62, 1.0)
            k += 1
    if ctl_header:
        h = s.add('Connector_Generic:Conn_02x03_Odd_Even', f'J{R}03', 'control', x0 + width - 25.4, yb,
                  footprint='Connector_PinHeader_2.54mm:PinHeader_2x03_P2.54mm_Vertical',
                  fields={'ref_at': (x0 + width - 25.4, yb - 7.62), 'val_at': (x0 + width - 25.4, yb + 7.62)})
        for pin_, net in zip(('1', '3', '5'), (f'{N}_90A', f'{N}_90B', f'{N}_180A')):
            s.label(h, pin_, net)
        s.label(h, '2', f'{N}_180B')
        s.gnd(h, '4')
        s.gnd(h, '6')
    return sw


def wilkinson(s, ref0, x, y, a, b, common, w70, lq, title):
    """Two quarter wave arms from common to a and b, 100 ohm across a and b."""
    s.text(title, x - 12.7, y - 12.7, 1.27, True)
    t1 = _tl(s, f'TL{ref0}', w70, lq, x, y - 7.62)
    t2 = _tl(s, f'TL{ref0 + 1}', w70, lq, x, y + 7.62)
    r = s.add('Device:R', f'R{ref0}', '100', x + 22.86, y, footprint=R0402,
              fields={'ref_at': (x + 26.67, y - 1.27), 'val_at': (x + 26.67, y + 1.27), 'left': True})
    s.label(t1, 1, common)
    s.label(t2, 1, common)
    s.label(t1, 2, a)
    s.label(t2, 2, b)
    s.label(r, 1, a)
    s.label(r, 2, b)


def combiner(s, x0, top, width, w70, lq, w50, l_link):
    s.frame(x0, top, x0 + width, top + 147.32, 'Combiner: four channels into one (three 2 way Wilkinsons)')
    wilkinson(s, 801, x0 + 30.48, top + 30.48, 'CH1_OUT', 'CH2_OUT', 'WK1_SUM', w70, lq, 'channels 1 and 2')
    wilkinson(s, 803, x0 + 30.48, top + 76.2, 'CH3_OUT', 'CH4_OUT', 'WK2_SUM', w70, lq, 'channels 3 and 4')
    l1 = _tl(s, 'TL805', w50, l_link, x0 + 101.6, top + 30.48)
    l2 = _tl(s, 'TL806', w50, l_link, x0 + 101.6, top + 76.2)
    s.text('links, equal length', x0 + 88.9, top + 17.78, 1.27, True)
    for t, a, b in ((l1, 'WK1_SUM', 'WK3_A'), (l2, 'WK2_SUM', 'WK3_B')):
        s.label(t, 1, a)
        s.label(t, 2, b)
    wilkinson(s, 807, x0 + 172.72, top + 53.34, 'WK3_A', 'WK3_B', 'COMB_OUT', w70, lq, 'all four')
    s.text('Arms 70.7 ohm, a quarter wave long. Resistors 100 ohm, 0402 thin film, on the arm ends.\n'
           'Every input sees the same path length to COMB_OUT: keep the layout symmetric.',
           x0 + 7.62, top + 118.11, 1.27)


def amp_filter(s, x0, top, width, w50):
    s.frame(x0, top, x0 + width, top + 142.24, 'Amplifier and filter, with a test SMA after each stage')
    yc = top + 45.72
    # combiner out: C701 to the amplifier, or move it to C702 to measure the combiner on J702
    c1 = _cap_h(s, 'C701', DC_BLOCK, x0 + 30.48, yc)
    c2 = _cap_h(s, 'C702', DC_BLOCK, x0 + 30.48, yc + 30.48, dnp=True)
    for c in (c1, c2):
        s.label(c, 1, 'COMB_OUT')
    j2 = s.add('Connector:Conn_Coaxial', 'J702', 'SMA test', x0 + 50.8, yc + 30.48, mirror='y', footprint=SMA,
               fields={'ref_at': (x0 + 50.8, yc + 24.13), 'val_at': (x0 + 50.8, yc + 36.83)})
    s.join(c2, 2, j2, 1)
    s.gnd(j2, 2)
    u = s.add('ride:PMA3-83LN+', 'U701', 'PMA3-83LN+', x0 + 88.9, yc, footprint=LNA_FOOTPRINT,
              fields={'Datasheet': LNA_URL, 'ref_at': (x0 + 88.9, yc - 15.24), 'val_at': (x0 + 88.9, yc - 12.7)})
    s.label(c1, 2, 'AMP_IN')
    s.label(u, '2', 'AMP_IN')
    s.gnd(u, '13')
    s.nc(u, '11')
    s.text('PMA3-83LN+ pins: 2 in, 8 out and +5 V,\npaddle and 1, 3 to 7, 9, 10 to ground,\n11 and 12 open.',
           x0 + 76.2, yc - 31.75, 1.0)
    l1 = s.add('Device:L', 'L701', '18n', x0 + 66.04, yc + 22.86, footprint=L0402,
               fields={'ref_at': (x0 + 69.85, yc + 21.59), 'val_at': (x0 + 69.85, yc + 24.13), 'left': True})
    s.label(l1, 1, 'AMP_IN')
    s.gnd(l1, 2)
    # supply into the output pin through 39 nH
    l2 = s.add('Device:L', 'L702', '39n', x0 + 114.3, yc + 22.86, footprint=L0402,
               fields={'ref_at': (x0 + 118.11, yc + 21.59), 'val_at': (x0 + 118.11, yc + 24.13), 'left': True})
    s.label(u, '8', 'AMP_OUT')
    s.label(l2, 1, 'AMP_OUT')
    s.label(l2, 2, 'AMP_VDD')
    for i, (ref, val) in enumerate((('C703', '10p'), ('C704', '10n'))):
        c = _cap_v(s, ref, val, x0 + 132.08 + 12.7 * i, yc + 33.02)
        s.label(c, 1, 'AMP_VDD')
        s.gnd(c, 2)
    fb = s.add('Device:R', 'R701', '0', x0 + 165.1, yc + 33.02, footprint=R0402,
               fields={'ref_at': (x0 + 168.91, yc + 31.75), 'val_at': (x0 + 168.91, yc + 34.29), 'left': True})
    s.label(fb, 1, 'AMP_VDD')
    s.power(fb, 2, 'power:+5V')
    # amplifier out: C705 to the filter, or C706 to measure the amplifier on J703
    c5 = _cap_h(s, 'C705', DC_BLOCK, x0 + 152.4, yc)
    c6 = _cap_h(s, 'C706', DC_BLOCK, x0 + 152.4, yc - 25.4, dnp=True)
    for c in (c5, c6):
        s.label(c, 1, 'AMP_OUT')
    j3 = s.add('Connector:Conn_Coaxial', 'J703', 'SMA test', x0 + 172.72, yc - 25.4, mirror='y', footprint=SMA,
               fields={'ref_at': (x0 + 172.72, yc - 31.75), 'val_at': (x0 + 172.72, yc - 19.05)})
    s.join(c6, 2, j3, 1)
    s.gnd(j3, 2)
    fl = s.add('ride:BPF', 'FL701', '5.8 GHz 10%', x0 + 190.5, yc, footprint='ride:BPF_3res_10pct',
               in_bom=False, fields={'ref_at': (x0 + 190.5, yc - 6.35), 'val_at': (x0 + 190.5, yc + 6.35)})
    s.join(c5, 2, fl, 1)
    jo = s.add('Connector:Conn_Coaxial', 'J704', 'SMA to AD8318', x0 + 228.6, yc, mirror='y', footprint=SMA,
               fields={'ref_at': (x0 + 228.6, yc - 6.35), 'val_at': (x0 + 228.6, yc + 6.35)})
    s.wire(fl.pin(2)[0], (x0 + 215.9, yc))
    s.wire((x0 + 215.9, yc), jo.pin(1)[0])
    s.gnd(jo, 2)
    s.text('Normal build: C701 and C705 fitted, C702 and C706 empty.\n'
           'Test the combiner: move C701 to C702 and measure on J702.\n'
           'Test the amplifier: move C705 to C706 and measure on J703.\n'
           'L701, L702, C703, C704 per the PMA3-83LN+ data sheet, Fig. 1. R701 is a 0 ohm link: lift it to\n'
           'switch the amplifier off without touching anything else.', x0 + 7.62, top + 101.6, 1.27)


def control(s, x0, top, width):
    s.frame(x0, top, x0 + width, top + 142.24, 'Control header to the Nucleo F446RE')
    h = s.add('Connector_Generic:Conn_02x10_Odd_Even', 'J601', 'to Nucleo', x0 + 50.8, top + 50.8,
              footprint='Connector_PinHeader_2.54mm:PinHeader_2x10_P2.54mm_Vertical',
              fields={'ref_at': (x0 + 50.8, top + 33.02), 'val_at': (x0 + 50.8, top + 68.58)})
    nets = []
    for e in range(1, 5):
        nets += [f'CH{e}_90A', f'CH{e}_90B', f'CH{e}_180A', f'CH{e}_180B']
    for i, net in enumerate(nets):
        s.label(h, str(i + 1), net, stub=5.08)
    s.label(h, '17', 'DET_VOUT', stub=5.08)
    s.power(h, '18', 'power:+5V', stub=5.08)
    s.gnd(h, '19', stub=5.08)
    s.gnd(h, '20', stub=5.08)
    nucleo = ['PC0 CN7-38', 'PC1 CN7-36', 'PC2 CN7-35', 'PC3 CN7-37', 'PC4 CN10-34', 'PC5 CN10-6', 'PC6 CN10-4',
              'PC7 CN10-19', 'PC8 CN10-2', 'PC9 CN10-1', 'PC10 CN7-1', 'PC11 CN7-2', 'PB12 CN10-16',
              'PB13 CN10-30', 'PB14 CN10-28', 'PB15 CN10-26', 'PA0 CN7-28 (A0)', '+5V CN7-18', 'GND CN7-20',
              'GND CN10-20']
    lines = '\n'.join(f'{i + 1:>2}  {n}' for i, n in enumerate(nucleo))
    s.text('Header pin to Nucleo pin\n' + lines, x0 + 106.68, top + 15.24, 1.27)
    s.text('Pins 1 to 16 are firmware lines 0 to 15 (firmware/README.md).\n'
           'Line A high takes the delay line, line B is its opposite.', x0 + 7.62, top + 93.98, 1.27)
    d = s.add('Connector_Generic:Conn_01x02', 'J602', 'from AD8318', x0 + 30.48, top + 116.84,
              footprint='Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical',
              fields={'ref_at': (x0 + 30.48, top + 110.49), 'val_at': (x0 + 30.48, top + 123.19)})
    s.label(d, '1', 'DET_VOUT')
    s.gnd(d, '2')
    s.text('AD8318 module: its own 7 to 15 V supply (it has a regulator).\n'
           'Its VOUT and GND come in on J602, and VOUT goes on to the Nucleo A0.', x0 + 50.8, top + 113.03, 1.27)


def power(s, x0, top, width):
    s.frame(x0, top, x0 + width, top + 142.24, 'Power: +5 V from the Nucleo, for the amplifier only')
    c = _cap_v(s, 'C501', '10u', x0 + 30.48, top + 38.1)
    s.power(c, 1, 'power:+5V')
    s.gnd(c, 2)
    led = s.add('Device:LED', 'D501', 'green', x0 + 76.2, top + 38.1, rot=90,
                footprint='LED_SMD:LED_0603_1608Metric',
                fields={'ref_at': (x0 + 81.28, top + 36.83), 'val_at': (x0 + 81.28, top + 39.37), 'left': True})
    r = s.add('Device:R', 'R501', '1k', x0 + 76.2, top + 55.88, footprint=R0402,
              fields={'ref_at': (x0 + 80.01, top + 54.61), 'val_at': (x0 + 80.01, top + 57.15), 'left': True})
    s.power(led, 2, 'power:+5V')
    s.join(led, 1, r, 1)
    s.gnd(r, 2)
    for i, (ref, net) in enumerate((('TP501', 'power:+5V'), ('TP502', 'power:GND'))):
        tp = s.add('Connector:TestPoint', ref, '+5V' if i == 0 else 'GND', x0 + 101.6 + 20.32 * i, top + 38.1,
                   footprint=TP, fields={'ref_at': (x0 + 101.6 + 20.32 * i, top + 31.75)})
        s.power(tp, 1, net)
    flags = s.add('power:PWR_FLAG', '#FLG501', 'PWR_FLAG', x0 + 30.48, top + 88.9)
    s.power(flags, 1, 'power:+5V')
    flag2 = s.add('power:PWR_FLAG', '#FLG502', 'PWR_FLAG', x0 + 76.2, top + 88.9)
    s.gnd(flag2, 1)
    s.text('The switches need no supply: they run off their control lines (about 5 uA).\n'
           'D501 shows the board has +5 V. Amplifier draws about 60 mA.', x0 + 7.62, top + 113.03, 1.27)


def coupons(s, x0, top, width, L, w70, lq):
    s.frame(x0, top, x0 + width, top + 142.24, 'Test coupons: break off and measure alone on the VNA')
    y = top + 30.48
    # filter
    j1 = s.add('Connector:Conn_Coaxial', 'J911', 'SMA', x0 + 15.24, y, footprint=SMA,
               fields={'ref_at': (x0 + 15.24, y - 6.35), 'val_at': (x0 + 15.24, y + 6.35)})
    f = s.add('ride:BPF', 'FL911', '5.8 GHz 10%', x0 + 45.72, y, footprint='ride:BPF_3res_10pct', in_bom=False,
              fields={'ref_at': (x0 + 45.72, y - 6.35), 'val_at': (x0 + 45.72, y + 6.35)})
    j2 = s.add('Connector:Conn_Coaxial', 'J912', 'SMA', x0 + 76.2, y, mirror='y', footprint=SMA,
               fields={'ref_at': (x0 + 76.2, y - 6.35), 'val_at': (x0 + 76.2, y + 6.35)})
    s.wire(j1.pin(1)[0], f.pin(1)[0])
    s.wire(f.pin(2)[0], j2.pin(1)[0])
    s.gnd(j1, 2)
    s.gnd(j2, 2)
    s.text('filter alone', x0 + 2.54, y - 15.24, 1.27, True)
    # thru line, to take the connectors out of every coupon measurement
    y2 = top + 66.04
    k1 = s.add('Connector:Conn_Coaxial', 'J921', 'SMA', x0 + 15.24, y2, footprint=SMA,
               fields={'ref_at': (x0 + 15.24, y2 - 6.35), 'val_at': (x0 + 15.24, y2 + 6.35)})
    t = _tl(s, 'TL921', L['W50'], 25.0, x0 + 45.72, y2)
    k2 = s.add('Connector:Conn_Coaxial', 'J922', 'SMA', x0 + 76.2, y2, mirror='y', footprint=SMA,
               fields={'ref_at': (x0 + 76.2, y2 - 6.35), 'val_at': (x0 + 76.2, y2 + 6.35)})
    s.wire(k1.pin(1)[0], t.pin(1)[0])
    s.wire(t.pin(2)[0], k2.pin(1)[0])
    s.gnd(k1, 2)
    s.gnd(k2, 2)
    s.text('thru line: measure first, subtract from the others', x0 + 2.54, y2 - 15.24, 1.27, True)
    # one Wilkinson
    y3 = top + 30.48
    jc = s.add('Connector:Conn_Coaxial', 'J931', 'SMA', x0 + 127, y3 + 22.86, footprint=SMA,
               fields={'ref_at': (x0 + 127, y3 + 16.51), 'val_at': (x0 + 127, y3 + 29.21)})
    s.label(jc, 1, 'CPN_SUM')
    s.gnd(jc, 2)
    wilkinson(s, 931, x0 + 160.02, y3 + 22.86, 'CPN_A', 'CPN_B', 'CPN_SUM', w70, lq, 'one Wilkinson')
    for i, net in enumerate(('CPN_A', 'CPN_B')):
        jj = s.add('Connector:Conn_Coaxial', f'J93{2 + i}', 'SMA', x0 + 223.52, y3 + 12.7 + 20.32 * i, mirror='y',
                   footprint=SMA, fields={'ref_at': (x0 + 223.52, y3 + 6.35 + 20.32 * i),
                                          'val_at': (x0 + 223.52, y3 + 19.05 + 20.32 * i)})
        s.label(jj, 1, net)
        s.gnd(jj, 2)
    s.text('The phase shifter coupon (coupon 9, above) uses the four spare switches.\n'
           'All coupons sit on the same panel and break off along a V cut.', x0 + 7.62, top + 113.03, 1.27)


def notes(s, x0, top, width, L):
    s.frame(x0, top, x0 + width, top + 497.84, 'Layout rules and line table')
    rows = [('TLx01 / TLx04', 'reference line, both stages', L['W50'], L['L_REF']),
            ('TLx02', '90 deg delay line', L['W50'], L['L_90']),
            ('TLx05', '180 deg delay line', L['W50'], L['L_180']),
            ('TLx03', 'joint between the stages', L['W50'], L['L_MID']),
            ('TLx06', 'feed to the combiner, all four equal', L['W50'], L['L_FEED']),
            ('TL801 to TL808 arms', 'Wilkinson arms, 70.7 ohm', L['W70'], L['LQ']),
            ('TL805, TL806', 'combiner links', L['W50'], L['L_LINK'])]
    table = '\n'.join(f'{a:<22}{b:<38}W {w:5.2f} mm   L {l:6.2f} mm' for a, b, w, l in rows)
    s.text('Line table (from the sims in experiments/)\n\n' + table, x0 + 7.62, top + 15.24, 1.27)
    s.text('Board: FR 4, 1.6 mm, er 4.4, 1 oz copper, solid ground on the bottom layer.\n'
           'Every TLINE length runs pad edge to pad edge and includes the DC block pads.\n'
           'Both paths of a stage carry the same DC block, so the cap adds no phase difference.\n'
           'Ground vias on both sides of every RF line, about every 2.5 mm.\n'
           'No other trace, via or text inside 3 mm of an RF line.\n'
           'Test points and both headers sit on the board edge, away from the RF.\n'
           'Every part is labelled on the silkscreen with its reference, and every SMA with its name.',
           x0 + 7.62, top + 101.6, 1.27)
    s.text('Before layout, still to check:\n'
           '1. U701 land pattern against Mini-Circuits PL-456 (QFN-12 3x3 placeholder now).\n'
           '2. The switch footprint has no ground paddle pad: add it, the data sheet grounds it.\n'
           '3. Filter widths and gaps (0.29 mm) against who makes the board.\n'
           '4. TLINE and BPF footprints are drawn in the layout step: ride:TL_*, ride:BPF_*.',
           x0 + 7.62, top + 177.8, 1.27)
