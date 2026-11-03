"""Generates receive-board.kicad_pcb, the layout for board B, from the netlist.

Run with KiCad's own Python (it has pcbnew):
  K=/Applications/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3
  $K hardware/kicad/gen_pcb.py            (reads build/receive-board.net)

Same input, same board: every position is computed here, nothing is placed by hand.
All sizes in mm. y grows down, as in KiCad.
"""
import json
import math
import os
import sys

import pcbnew

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_footprints  # noqa: E402
from sexpr import find, parse, unq  # noqa: E402

NETLIST = os.path.join(HERE, 'build', 'receive-board.net')
OUT = os.path.join(HERE, 'receive-board.kicad_pcb')
KICAD_FP = gen_footprints.KICAD_FP

W50, W70 = 3.26, 1.67
SW_W = 0.2          # traces at the 1x1 mm switch pins
CTL_W = 0.25        # control lines
FAN_DX_DLY = 0.7    # sideways reach of the delay line fans
FAN_DY_REF = 2.6    # outward reach of the reference line fans
IO_FAN = 1.0        # cap to switch common pin
OUT_FAN = 2.0       # last switch to the feed cap
P = 21.5            # channel row pitch
WK_D = 5.0          # Wilkinson arm ends, centre to centre
VIA_D, VIA_DRILL = 0.6, 0.3
FENCE = 2.5         # ground via pitch along RF lines
SMA_X = 2.64        # edge SMA centre from the board edge: pads stop 0.1 mm inside the edge


def mm(v):
    return pcbnew.FromMM(v)


def V(x, y):
    return pcbnew.VECTOR2I(mm(x), mm(y))


def xy(v):
    return pcbnew.ToMM(v.x), pcbnew.ToMM(v.y)


# ---------------------------------------------------------------- netlist
net_sx = parse(open(NETLIST).read())
COMPS = {}
for c in find(find(net_sx, 'components')[0], 'comp'):
    ref = unq(find(c, 'ref')[0][1])
    fields = {}
    for fl in find(find(c, 'fields')[0], 'field') if find(c, 'fields') else []:
        name = unq(find(fl, 'name')[0][1])
        fields[name] = unq(fl[2]) if len(fl) > 2 else ''
    COMPS[ref] = dict(value=unq(find(c, 'value')[0][1]), fp=unq(find(c, 'footprint')[0][1]), fields=fields)
NETS = {}
for n in find(find(net_sx, 'nets')[0], 'net'):
    NETS[unq(find(n, 'name')[0][1])] = [(unq(find(x, 'ref')[0][1]), unq(find(x, 'pin')[0][1]))
                                         for x in find(n, 'node')]
PIN_NET = {node: name for name, nodes in NETS.items() for node in nodes}

# footprints from the netlist, written fresh every run
gen_footprints.write_all({(float(COMPS[r]['fields']['Width_mm']), float(COMPS[r]['fields']['Length_mm']))
                          for r in COMPS if r.startswith('TL')})

board = pcbnew.NewBoard(OUT)
NETINFO = {}
for name in sorted(NETS):
    ni = pcbnew.NETINFO_ITEM(board, name)
    board.Add(ni)
    NETINFO[name] = ni
GND = NETINFO['GND']


def net_of(name):
    """Net by name; local labels come out of the netlist with a leading slash."""
    return NETINFO[name] if name in NETINFO else NETINFO['/' + name]

FPS = {}


def load(libname, ref, value, trace=None, board_only=False):
    lib, name = libname.split(':')
    path = os.path.join(HERE, 'ride.pretty') if lib == 'ride' else os.path.join(KICAD_FP, lib + '.pretty')
    fp = pcbnew.FootprintLoad(path, name)
    if fp is None:
        raise SystemExit('missing footprint ' + libname)
    fp.SetReference(ref)
    fp.SetValue(value)
    fp.SetFPID(pcbnew.LIB_ID(lib, name))
    if trace:
        fp.SetField('Trace', trace)
        fp.GetField('Trace').SetVisible(False)
    if board_only:
        fp.SetAttributes(fp.GetAttributes() | pcbnew.FP_BOARD_ONLY | pcbnew.FP_EXCLUDE_FROM_BOM |
                         pcbnew.FP_EXCLUDE_FROM_POS_FILES)
    board.Add(fp)
    for pad in fp.Pads():
        net = PIN_NET.get((ref, pad.GetNumber()))
        if net:
            pad.SetNet(NETINFO[net])
    FPS[ref] = fp
    return fp


for ref in sorted(COMPS):
    load(COMPS[ref]['fp'], ref, COMPS[ref]['value'], COMPS[ref]['fields'].get('Trace'))


def place(ref, x, y, rot=0.0):
    fp = FPS[ref]
    fp.SetOrientationDegrees(rot)
    fp.SetPosition(V(x, y))
    return fp


def pad(ref, num):
    return xy(next(p for p in FPS[ref].Pads() if p.GetNumber() == num).GetPosition())


def rot_of(ux, uy):
    return math.degrees(math.atan2(-uy, ux))


RF_PATHS = []       # (points, width) of every RF copper run, for the via fence


def track(net, pts, w, rf=False):
    for a, b in zip(pts, pts[1:]):
        t = pcbnew.PCB_TRACK(board)
        t.SetStart(V(*a))
        t.SetEnd(V(*b))
        t.SetWidth(mm(w))
        t.SetLayer(pcbnew.F_Cu)
        t.SetNet(net_of(net))
        board.Add(t)
    if rf:
        RF_PATHS.append((pts, w))


def via(x, y, net='GND'):
    v = pcbnew.PCB_VIA(board)
    v.SetPosition(V(x, y))
    v.SetWidth(mm(VIA_D))
    v.SetDrill(mm(VIA_DRILL))
    v.SetLayerPair(pcbnew.F_Cu, pcbnew.B_Cu)
    v.SetNet(net_of(net))
    board.Add(v)
    return v


def tline(ref, start, ux, uy):
    """Put a line so its pad 1 end sits at start, running along (ux, uy)."""
    w, length = float(COMPS[ref]['fields']['Width_mm']), float(COMPS[ref]['fields']['Length_mm'])
    if length in gen_footprints.ARCH:
        path, _ = gen_footprints.arch_path(length)
        span = path[-1][0] - path[0][0]
    else:
        path, span = [(-length / 2, 0), (length / 2, 0)], length
    cx, cy = start[0] + ux * span / 2, start[1] + uy * span / 2
    place(ref, cx, cy, rot_of(ux, uy))
    # centre line in board coordinates, for the via fence
    RF_PATHS.append(([(cx + px * ux - py * uy, cy + px * uy + py * ux) for px, py in path], w))
    return start[0] + ux * span, start[1] + uy * span


def neck(net, a, b):
    """Short joint inside the copper of both ends so the line and pad count as connected."""
    track(net, [a, b], 0.5)


# ---------------------------------------------------------------- one phase shifter row
CAP_SPAN = 1.24     # 0402 pad 1 centre to the far edge of pad 2


def fans(l_ref, l_dly):
    span_d = gen_footprints.arch_path(l_dly)[0][-1][0] * 2 if l_dly in gen_footprints.ARCH else l_dly
    dx_r = FAN_DX_DLY + (span_d - l_ref) / 2
    f = math.hypot(dx_r, FAN_DY_REF)
    dy_d = math.sqrt(f * f - FAN_DX_DLY ** 2)
    return dx_r, dy_d, f


FAN_REPORT = {}


def control_escape(u, pin, side_x, cap):
    """Control pin to its 33 pF cap, the cap's ground end to a via."""
    px, py = pad(u, pin)
    sy = -1 if py < FPS[u].GetPosition().y / 1e6 else 1
    e = (px + side_x * 0.4, py + sy * 0.4)
    c1 = (e[0], e[1] + sy * 1.0)
    place(cap, c1[0], c1[1] + sy * 0.48, 90 if sy < 0 else -90)
    track(PIN_NET[(u, pin)], [(px, py), e, c1], SW_W)
    g = pad(cap, '2')
    track('GND', [g, (g[0], g[1] + sy * 0.9)], 0.3)
    via(g[0], g[1] + sy * 0.9)


def switch_ground(u):
    x, y = xy(FPS[u].GetPosition())
    for sy in (-1, 1):
        track('GND', [(x, y), (x, y + sy * 1.4)], SW_W)
        via(x, y + sy * 1.4)


def stage(R, k0, xa, y, l_ref, l_dly, caps):
    """Switches U{R}0{k0} (input side, turned 180) and U{R}0{k0+1}. Returns x of the second switch."""
    ua, ub = f'U{R}0{k0}', f'U{R}0{k0 + 1}'
    c_ref, c_dly = f'C{R}{caps[0]:02d}', f'C{R}{caps[1]:02d}'
    t_ref, t_dly = f'TL{R}{caps[0] - 1:02d}', f'TL{R}{caps[1] - 1:02d}'
    dx_r, dy_d, f = fans(l_ref, l_dly)
    FAN_REPORT[(l_ref, l_dly)] = (dx_r, dy_d, f)
    place(ua, xa, y, 180)
    xb = xa + 0.97 + 2 * dx_r + CAP_SPAN + l_ref
    place(ub, xb, y, 0)
    for (c, t, dx, dy, pin_a, pin_b) in ((c_ref, t_ref, dx_r, FAN_DY_REF, '1', '3'),
                                         (c_dly, t_dly, FAN_DX_DLY, -dy_d, '3', '1')):
        pa, pb = pad(ua, pin_a), pad(ub, pin_b)
        c1 = (pa[0] + dx, pa[1] + dy)
        place(c, c1[0] + 0.48, c1[1], 0)
        track(PIN_NET[(ua, pin_a)], [pa, c1], SW_W)
        s = (c1[0] + CAP_SPAN, c1[1])
        e = tline(t, s, 1, 0)
        neck(PIN_NET[(c, '2')], pad(c, '2'), (s[0] + 0.3, s[1]))
        track(PIN_NET[(ub, pin_b)], [(e[0] - 0.3, e[1]), e, pb], SW_W)
    for u in (ua, ub):
        switch_ground(u)
    return xb


def row(n, y, out_target=None):
    R = str(n)
    j = f'J{R}01'
    place(j, SMA_X, y, 180)
    c1 = f'C{R}01'
    place(c1, 5.08 + 2.0 + 0.48, y, 0)
    track(PIN_NET[(j, '1')], [(4.3, y), pad(c1, '1')], 0.5)
    xa = pad(c1, '2')[0] + IO_FAN + 0.485
    xb = stage(R, 1, xa, y, LEN['ref'], LEN['d90'], (2, 3))
    track(PIN_NET[(c1, '2')], [pad(c1, '2'), pad(f'U{R}01', '5')], SW_W)
    # joint between the stages
    cj = f'C{R}04'
    p5 = pad(f'U{R}02', '5')
    place(cj, p5[0] + IO_FAN + 0.48, y, 0)
    track(PIN_NET[(cj, '1')], [p5, pad(cj, '1')], SW_W)
    s = (pad(cj, '1')[0] + CAP_SPAN, y)
    e = tline(f'TL{R}03', s, 1, 0)
    neck(PIN_NET[(cj, '2')], pad(cj, '2'), (s[0] + 0.3, y))
    xc = e[0] + IO_FAN + 0.485
    xd = stage(R, 3, xc, y, LEN['ref'], LEN['d180'], (5, 6))
    track(PIN_NET[(f'TL{R}03', '2')], [(e[0] - 0.3, y), pad(f'U{R}03', '5')], SW_W)
    # control pins: first switch of a stage has them on its left, second on its right
    for i, u in enumerate([f'U{R}0{k}' for k in range(1, 5)]):
        side = -1 if i % 2 == 0 else 1
        mine = [f'C{R}{31 + 2 * i}', f'C{R}{32 + 2 * i}']
        for pin in ('4', '6'):
            cap = next(c for c in mine if PIN_NET[(c, '1')] == PIN_NET[(u, pin)])
            control_escape(u, pin, side, cap)
    # output
    co = f'C{R}07'
    p5 = pad(f'U{R}04', '5')
    p1 = (p5[0] + OUT_FAN, y)
    if out_target is None:          # coupon: straight on to its own SMA
        place(co, p1[0] + 0.48, y, 0)
        track(PIN_NET[(co, '1')], [p5, p1], SW_W)
        jx = pad(co, '2')[0] + 0.28 + 1.6 + 2.54
        place(f'J{R}02', jx, y, 0)
        track(PIN_NET[(co, '2')], [pad(co, '2'), (jx - 2.0, y)], 0.5)
        return jx + 2.64, (xa, xb, xc, xd)
    tx, ty = out_target
    ang = math.asin((ty - y) / (CAP_SPAN + LEN['feed']))
    ux, uy = math.cos(ang), math.sin(ang)
    place(co, p1[0] + 0.48 * ux, p1[1] + 0.48 * uy, rot_of(ux, uy))
    track(PIN_NET[(co, '1')], [p5, p1], SW_W)
    s = (p1[0] + CAP_SPAN * ux, p1[1] + CAP_SPAN * uy)
    end = tline(f'TL{R}06', s, ux, uy)
    neck(PIN_NET[(co, '2')], pad(co, '2'), (s[0] + 0.3 * ux, s[1] + 0.3 * uy))
    return end, (xa, xb, xc, xd)


def feed_end_x(y_row, y_target):
    """x where a channel's feed line ends, before the row is placed (same for every row)."""
    xa = 5.08 + 2.0 + 0.96 + IO_FAN + 0.485
    dx1 = fans(LEN['ref'], LEN['d90'])[0]
    dx2 = fans(LEN['ref'], LEN['d180'])[0]
    xb = xa + 0.97 + 2 * dx1 + CAP_SPAN + LEN['ref']
    xc = xb + 0.485 + IO_FAN + CAP_SPAN + LEN['mid'] + IO_FAN + 0.485
    xd = xc + 0.97 + 2 * dx2 + CAP_SPAN + LEN['ref']
    ang = math.asin((y_target - y_row) / (CAP_SPAN + LEN['feed']))
    return xd + 0.485 + OUT_FAN + (CAP_SPAN + LEN['feed']) * math.cos(ang)


def length(ref):
    return float(COMPS[ref]['fields']['Length_mm'])


LEN = dict(ref=length('TL101'), d90=length('TL102'), mid=length('TL103'), d180=length('TL105'),
           feed=length('TL106'), arm=length('TL801'), link=length('TL805'), thru=length('TL921'))


def wilkinson(r0, res, c_pt, a_pt, b_pt):
    """Arms TL{r0} (common to a) and TL{r0+1} (common to b), resistor across a and b."""
    for ref, end in ((f'TL{r0}', a_pt), (f'TL{r0 + 1}', b_pt)):
        dx, dy = end[0] - c_pt[0], end[1] - c_pt[1]
        n = math.hypot(dx, dy)
        tline(ref, c_pt, dx / n, dy / n)
    rx = a_pt[0]
    place(res, rx, (a_pt[1] + b_pt[1]) / 2, -90 if a_pt[1] < b_pt[1] else 90)
    track(PIN_NET[(res, '1')], [a_pt, pad(res, '1')], 0.5)
    track(PIN_NET[(res, '2')], [b_pt, pad(res, '2')], 0.5)


# ---------------------------------------------------------------- board outline numbers
ROWS = [-1.5 * P, -0.5 * P, 0.5 * P, 1.5 * P]
YT, YB = -50.0, 52.0                # main board top (V cut) and bottom edge
TAB_H = 40.0
TT = YT - TAB_H                     # panel top edge
SLOT = 2.0

# ---------------------------------------------------------------- channels and combiner
wk1_y, wk2_y = -P, P
ax = feed_end_x(ROWS[0], wk1_y - WK_D / 2)
for n, y in zip(range(1, 5), ROWS):
    wy = wk1_y if n <= 2 else wk2_y
    target = (ax, wy - WK_D / 2 if n % 2 else wy + WK_D / 2)
    end, XS = row(n, y, target)
arm_dx = math.sqrt(LEN['arm'] ** 2 - (WK_D / 2) ** 2)
C1, C2 = (ax + arm_dx, wk1_y), (ax + arm_dx, wk2_y)
wilkinson(801, 'R801', C1, (ax, wk1_y - WK_D / 2), (ax, wk1_y + WK_D / 2))
wilkinson(803, 'R803', C2, (ax, wk2_y - WK_D / 2), (ax, wk2_y + WK_D / 2))
# links: the 10 mm line, then a straight 50 ohm extension on to the last Wilkinson (see the fab note)
LINK_ANG = math.radians(65)
reach = (P - WK_D / 2) / math.sin(LINK_ANG)
x3 = C1[0] + reach * math.cos(LINK_ANG)
for ref, cpt, sgn in (('TL805', C1, 1), ('TL806', C2, -1)):
    ux, uy = math.cos(LINK_ANG), sgn * math.sin(LINK_ANG)
    e = tline(ref, cpt, ux, uy)
    tgt = (x3, -sgn * WK_D / 2)
    track(PIN_NET[(ref, '2')], [(e[0] - 0.3 * ux, e[1] - 0.3 * uy), tgt], W50, rf=True)
EXT_LEN = reach - LEN['link']
C3 = (x3 + arm_dx, 0.0)
wilkinson(807, 'R807', C3, (x3, -WK_D / 2), (x3, WK_D / 2))

# ---------------------------------------------------------------- amplifier, filter, test SMAs
place('C701', C3[0] + 1.5 + 0.48, 0, 0)
track('COMB_OUT', [C3, pad('C701', '1')], 0.5)
place('C702', C3[0] + 1.2, 2.0, -90)
track('COMB_OUT', [C3, pad('C702', '1')], 0.5)
xu = pad('C701', '2')[0] + 4.0 + 1.315
place('U701', xu, 0, 0)
track('AMP_IN', [pad('C701', '2'), pad('U701', '2')], 0.25)
for p_ in ('1', '3', '4', '5', '6', '7', '9', '10'):      # grounded pins: short stubs to the paddle
    px, py = pad('U701', p_)
    ix, iy = (xu + math.copysign(1.0, px - xu), py) if abs(px - xu) > 1 else (px, math.copysign(1.0, py))
    track('GND', [(ix, iy), (xu + (ix - xu) * 0.7, iy * 0.7)], 0.2)
for vx, vy in ((-0.45, -0.45), (0.45, -0.45), (-0.45, 0.45), (0.45, 0.45)):
    via(xu + vx, vy)
xl1 = xu - 2.4
place('L701', xl1, 1.48, -90)
track('AMP_IN', [(xl1, 0), pad('L701', '1')], 0.4)
g = pad('L701', '2')
track('GND', [g, (g[0], g[1] + 0.9)], 0.3)
via(g[0], g[1] + 0.9)
xo = pad('U701', '8')[0]
xl2 = xo + 1.3
place('L702', xl2, 1.48, -90)
track('AMP_OUT', [(xl2, 0), pad('L702', '1')], 0.4)
track('AMP_VDD', [pad('L702', '2'), (xl2, 3.4), (xl2 + 3.6, 3.4)], 0.4)
for i, ref in enumerate(('C703', 'C704', 'R701')):
    place(ref, xl2 + 1.2 * (i + 1), 4.0, -90)
    if ref != 'R701':
        g = pad(ref, '2')
        track('GND', [g, (g[0], g[1] + 0.9)], 0.3)
        via(g[0], g[1] + 0.9)
place('C706', xo + 3.0, -1.5, 90)
track('AMP_OUT', [pad('U701', '8'), (xo + 5.6, 0)], 0.25)
track('AMP_OUT', [(xo + 3.0, 0), pad('C706', '1')], 0.4)
place('C705', xo + 5.6 + 0.48, 0, 0)
fl_strips, fl_dy = gen_footprints.bpf_geometry()
fl_half = 2 * gen_footprints.BPF_L + gen_footprints.BPF_STUB
fx = pad('C705', '2')[0] + 0.28 + fl_half
place('FL701', fx, -fl_dy)
neck('Net-(FL701-IN)', pad('C705', '2'), (fx - fl_half + 0.3, 0))
fl_out = (fx + fl_half, -2 * fl_dy)

# ---------------------------------------------------------------- coupons on the tab
cy = YT - 9.0
piece1_r, _ = row(9, cy)
p2_l = piece1_r + SLOT
place('J911', p2_l + SMA_X, YT - 8.18, 180)
f2x = p2_l + 5.08 - 0.3 + fl_half
place('FL911', f2x, YT - 8.18 - fl_dy)
p2_r = f2x + fl_half - 0.3 + 5.08
place('J912', p2_r - SMA_X, YT - 8.18 - 2 * fl_dy, 0)
p3_l = p2_r + SLOT
place('J921', p3_l + SMA_X, YT - 6.0, 180)
e = tline('TL921', (p3_l + 5.08, YT - 6.0), 1, 0)
neck(PIN_NET[('J921', '1')], (p3_l + 4.5, YT - 6.0), (p3_l + 5.4, YT - 6.0))
XR = max(e[0] + 5.08, fl_out[0] + 5.08 + 2.0)
place('J922', XR - SMA_X, YT - 6.0, 0)
if e[0] < XR - 5.08:
    track(PIN_NET[('J922', '1')], [(e[0] - 0.3, e[1]), (XR - 4.5, e[1])], W50, rf=True)
neck(PIN_NET[('J922', '1')], (XR - 5.4, YT - 6.0), (XR - 4.5, YT - 6.0))
yw = YT - 28.0
place('J931', p3_l + SMA_X, yw, 180)
cw = (p3_l + 5.08 - 0.2, yw)
wilkinson(931, 'R931', cw, (cw[0] + arm_dx, yw - WK_D / 2), (cw[0] + arm_dx, yw + WK_D / 2))
for ref, sgn, net in (('J932', -1, 'CPN_A'), ('J933', 1, 'CPN_B')):
    place(ref, XR - SMA_X, yw + sgn * 6.0, 0)
    a = (cw[0] + arm_dx, yw + sgn * WK_D / 2)
    track(net, [a, (a[0] + 3.5, yw + sgn * 6.0), (XR - 4.5, yw + sgn * 6.0)], W50, rf=True)

# main board right edge parts
place('J704', XR - SMA_X, fl_out[1], 0)
track('Net-(FL701-OUT)', [(fl_out[0] - 0.3, fl_out[1]), (XR - 4.5, fl_out[1])], W50, rf=True)
J703_Y, J702_Y = -30.0, 14.0
place('J703', XR - SMA_X, J703_Y, 0)
c6 = pad('C706', '2')
track('Net-(J703-In)', [c6, (c6[0], c6[1] - 1.8)], 0.5)
track('Net-(J703-In)', [(c6[0], c6[1] - 1.8), (c6[0], J703_Y), (XR - 4.5, J703_Y)], W50, rf=True)
c2 = pad('C702', '2')
track('Net-(J702-In)', [c2, (c2[0], c2[1] + 1.8)], 0.5)
place('J702', XR - SMA_X, J702_Y, 0)
track('Net-(J702-In)', [(c2[0], c2[1] + 1.8), (c2[0], J702_Y), (XR - 4.5, J702_Y)], W50, rf=True)

# ---------------------------------------------------------------- control, power, headers (bottom edge)
hy = YB - 3.5
place('J601', 10.0, hy, 90)
place('J602', 10.0 + 2.54 * 10 + 4.0, hy, 90)
px0 = 45.0
place('C501', px0, hy - 1.0, 90)
g = pad('C501', '2')
track('GND', [g, (g[0] - 1.0, g[1])], 0.3)
via(g[0] - 1.0, g[1])
place('D501', px0 + 5.0, hy - 1.0, 0)
place('R501', px0 + 8.0, hy - 1.0, 0)
track('Net-(D501-K)', [pad('D501', '1'), pad('R501', '1')], 0.3) if pad('D501', '1')[0] > pad('R501', '1')[0] \
    else track('Net-(D501-K)', [pad('D501', '1'), (pad('D501', '1')[0], hy - 2.6), (pad('R501', '1')[0], hy - 2.6),
                                pad('R501', '1')], 0.3)
place('TP501', px0 + 14.0, hy - 1.0)
place('TP502', px0 + 19.0, hy - 1.0)
# the phase shifter coupon's own control header, top of the tab
place('J903', 10.0, TT + 6.0, 90)

# ---------------------------------------------------------------- outline, slots, V cut, holes
def edge_rect(x0, y0, x1, y1, layer=pcbnew.Edge_Cuts):
    s = pcbnew.PCB_SHAPE(board)
    s.SetShape(pcbnew.SHAPE_T_RECT)
    s.SetStart(V(x0, y0))
    s.SetEnd(V(x1, y1))
    s.SetLayer(layer)
    s.SetWidth(mm(0.1))
    board.Add(s)


def seg(a, b, layer, w=0.15):
    s = pcbnew.PCB_SHAPE(board)
    s.SetShape(pcbnew.SHAPE_T_SEGMENT)
    s.SetStart(V(*a))
    s.SetEnd(V(*b))
    s.SetLayer(layer)
    s.SetWidth(mm(w))
    board.Add(s)


edge_rect(0, TT, XR, YB)
SLOTS = []
BITES = []
for sx in (piece1_r, p2_r):
    mid = (TT + YT) / 2
    for y0, y1 in ((TT + 2.5, mid - 1.5), (mid + 1.5, YT)):
        edge_rect(sx, y0, sx + SLOT, y1)
        SLOTS.append((sx, y0, sx + SLOT, y1))
    for yb in (TT + 0.45, TT + 1.25, TT + 2.05, mid - 0.8, mid, mid + 0.8):
        BITES.append((sx + SLOT / 2, yb))
seg((0, YT), (XR, YT), pcbnew.User_1, 0.2)


def board_only_holes(ref, holes, drill):
    fp = pcbnew.FOOTPRINT(board)
    fp.SetReference(ref)
    fp.SetValue('mouse bites' if drill < 1 else 'M3')
    fp.SetAttributes(pcbnew.FP_BOARD_ONLY | pcbnew.FP_EXCLUDE_FROM_BOM | pcbnew.FP_EXCLUDE_FROM_POS_FILES)
    fp.Reference().SetVisible(False)
    fp.Value().SetVisible(False)
    for hx, hy_ in holes:
        p_ = pcbnew.PAD(fp)
        p_.SetAttribute(pcbnew.PAD_ATTRIB_NPTH)
        p_.SetShape(pcbnew.PAD_SHAPE_CIRCLE)
        p_.SetSize(V(drill, drill))
        p_.SetDrillSize(V(drill, drill))
        ls = pcbnew.LSET.AllCuMask()
        ls.AddLayer(pcbnew.F_Mask)
        ls.AddLayer(pcbnew.B_Mask)
        p_.SetLayerSet(ls)
        p_.SetPosition(V(hx, hy_))
        p_.SetLocalClearance(mm(0.5))
        fp.Add(p_)
    board.Add(fp)
    FPS[ref] = fp


board_only_holes('MB1', BITES, 0.5)
for i, (hx, hy_) in enumerate(((4, YT + 4), (XR - 4, YT + 4), (4, YB - 4), (XR - 4, YB - 4))):
    load('MountingHole:MountingHole_3.2mm_M3', f'H{i + 1}', 'M3', board_only=True)
    place(f'H{i + 1}', hx, hy_)
    for p_ in FPS[f'H{i + 1}'].Pads():
        p_.SetLocalClearance(mm(0.5))

# ---------------------------------------------------------------- ground vias
NON_GND = [p_ for fp in board.GetFootprints() for p_ in fp.Pads() if p_.GetNetname() != 'GND']
GND_PADS = [p_ for fp in board.GetFootprints() for p_ in fp.Pads() if p_.GetNetname() == 'GND']
TRACKS = [t for t in board.GetTracks() if t.GetClass() == 'PCB_TRACK' and t.GetNetname() != 'GND']
GROUND_VIAS = [xy(t.GetPosition()) for t in board.GetTracks() if t.GetClass() == 'PCB_VIA']
KEEP_RF, KEEP_OTHER = 1.3, 0.55


def bbox_hits(items, x, y, r):
    out = []
    for it in items:
        bb = it.GetBoundingBox()
        if (pcbnew.ToMM(bb.GetLeft()) - r <= x <= pcbnew.ToMM(bb.GetRight()) + r and
                pcbnew.ToMM(bb.GetTop()) - r <= y <= pcbnew.ToMM(bb.GetBottom()) + r):
            out.append(it)
    return out


def inside_board(x, y, m):
    if not (m <= x <= XR - m and TT + m <= y <= YB - m):
        return False
    if abs(y - YT) < m:
        return False
    for sx0, sy0, sx1, sy1 in SLOTS:
        if sx0 - m <= x <= sx1 + m and sy0 - m <= y <= sy1 + m:
            return False
    return all(math.hypot(x - bx, y - by) > m + 0.25 for bx, by in BITES)


FILTER_BOXES = []
for r_ in ('FL701', 'FL911'):
    bb = FPS[r_].GetBoundingBox(False)
    FILTER_BOXES.append((pcbnew.ToMM(bb.GetLeft()) - 1.3, pcbnew.ToMM(bb.GetTop()) - 1.3,
                         pcbnew.ToMM(bb.GetRight()) + 1.3, pcbnew.ToMM(bb.GetBottom()) + 1.3))


def via_ok(x, y):
    if not inside_board(x, y, 1.0):
        return False
    if any(a <= x <= c and b <= y <= d for a, b, c, d in FILTER_BOXES):
        return False
    pos = V(x, y)
    for it in bbox_hits(NON_GND, x, y, KEEP_RF):
        if it.HitTest(pos, mm(KEEP_RF)):
            return False
    for it in bbox_hits(TRACKS, x, y, KEEP_RF):
        if it.HitTest(pos, mm(KEEP_RF)):
            return False
    for it in bbox_hits(GND_PADS, x, y, KEEP_OTHER):
        if it.HitTest(pos, mm(KEEP_OTHER)):
            return False
    return all(math.hypot(x - vx, y - vy) >= 1.0 for vx, vy in GROUND_VIAS)


def add_ground_via(x, y):
    x, y = round(x, 3), round(y, 3)
    if via_ok(x, y):
        via(x, y)
        GROUND_VIAS.append((x, y))
        return True
    return False


fence = 0
for pts, w in RF_PATHS:
    off = w / 2 + 1.5
    for a, b in zip(pts, pts[1:]):
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy)
        if n < 0.5:
            continue
        ux, uy = dx / n, dy / n
        steps = max(1, int(round(n / FENCE)))
        for i in range(steps + 1):
            t = n * i / steps
            for sgn in (-1, 1):
                fence += add_ground_via(a[0] + ux * t - sgn * uy * off, a[1] + uy * t + sgn * ux * off)
stitch = 0
gx = 2.5
while gx < XR:
    gy = TT + 2.5
    while gy < YB:
        stitch += add_ground_via(gx, gy)
        gy += 5.0
    gx += 5.0

# ---------------------------------------------------------------- zones
def zone(layer, clearance):
    z = pcbnew.ZONE(board)
    z.SetLayer(layer)
    z.SetNet(GND)
    ol = z.Outline()
    ol.NewOutline()
    for px_, py_ in ((0.4, TT + 0.4), (XR - 0.4, TT + 0.4), (XR - 0.4, YB - 0.4), (0.4, YB - 0.4)):
        ol.Append(mm(px_), mm(py_))
    z.SetLocalClearance(mm(clearance))
    z.SetPadConnection(pcbnew.ZONE_CONNECTION_FULL)
    z.SetIslandRemovalMode(pcbnew.ISLAND_REMOVAL_MODE_ALWAYS)
    z.SetMinThickness(mm(0.25))
    board.Add(z)
    return z


for sx0, sy0, sx1, sy1 in SLOTS:          # no pour within 0.4 mm of a routed slot
    k = pcbnew.ZONE(board)
    k.SetIsRuleArea(True)
    k.SetDoNotAllowZoneFills(True)
    k.SetDoNotAllowVias(False)
    k.SetDoNotAllowTracks(False)
    k.SetDoNotAllowPads(False)
    k.SetDoNotAllowFootprints(False)
    k.SetLayerSet(pcbnew.LSET.AllCuMask())
    ol = k.Outline()
    ol.NewOutline()
    for px_, py_ in ((sx0 - 0.4, sy0 - 0.4), (sx1 + 0.4, sy0 - 0.4), (sx1 + 0.4, sy1 + 0.4), (sx0 - 0.4, sy1 + 0.4)):
        ol.Append(mm(px_), mm(py_))
    board.Add(k)
ZT = zone(pcbnew.F_Cu, 1.0)
ZB = zone(pcbnew.B_Cu, 0.3)

# ---------------------------------------------------------------- silkscreen
SILK_BOXES = []
TEXT_SIZE = 0.8


def silk_free(box, margin=0.15):
    x0, y0, x1, y1 = box
    if not (inside_board(x0, y0, 0.3) and inside_board(x1, y1, 0.3) and inside_board(x0, y1, 0.3)
            and inside_board(x1, y0, 0.3)):
        return False
    for sx0, sy0, sx1, sy1 in SILK_BOXES:
        if x0 < sx1 + margin and sx0 - margin < x1 and y0 < sy1 + margin and sy0 - margin < y1:
            return False
    r = pcbnew.BOX2I(V(x0 - margin, y0 - margin), V(x1 - x0 + 2 * margin, y1 - y0 + 2 * margin))
    for fp in board.GetFootprints():
        if not fp.GetBoundingBox(False).Intersects(r):
            continue
        for p_ in fp.Pads():
            if p_.GetBoundingBox().Intersects(r) and p_.HitTest(r, False, 0):
                return False
    for t in board.GetTracks():          # vias are tented, silk may cross them
        if t.GetClass() == 'PCB_VIA':
            continue
        if t.GetBoundingBox().Intersects(r) and t.HitTest(r, False, 0):
            return False
    return True


def box_of(text):
    bb = text.GetBoundingBox()
    return (pcbnew.ToMM(bb.GetLeft()), pcbnew.ToMM(bb.GetTop()), pcbnew.ToMM(bb.GetRight()), pcbnew.ToMM(bb.GetBottom()))


def find_spot(text, x, y, rmax=8.0):
    for r in [0] + [0.6 * k for k in range(1, int(rmax / 0.6) + 1)]:
        for k in range(16 if r else 1):
            a = 2 * math.pi * k / 16
            text.SetPosition(V(x + r * math.cos(a), y + r * math.sin(a)))
            b = box_of(text)
            if silk_free(b):
                SILK_BOXES.append(b)
                return True
    return False


UNPLACED = []


def label(txt, x, y, size=1.0, rmax=8.0):
    t = pcbnew.PCB_TEXT(board)
    t.SetText(txt)
    t.SetLayer(pcbnew.F_SilkS)
    t.SetTextSize(V(size, size))
    t.SetTextThickness(mm(size * 0.15))
    board.Add(t)
    if not find_spot(t, x, y, rmax):
        UNPLACED.append(txt)
        board.Remove(t)
    return t


for fp in board.GetFootprints():
    for it in fp.GraphicalItems():
        if it.GetLayer() == pcbnew.F_SilkS:
            SILK_BOXES.append(box_of(it))
TAG_CH = 'T3 T6 T7 T10  R2 R3 R5 R6 R7 R15'
for n, y in zip(range(1, 5), ROWS):
    label(f'CH{n}  T3 T6 T7 T10\nR2 R3 R5 R6 R7 R15', 14.0, y + 8.5, 1.0, 16)
    label(f'J{n}01 ANT{n}  T7 T10', 9.0, y - 7.0, 0.8, 12)
label('COMBINER\nT4 T7  R7 R9', C1[0] + 8.0, -12.0, 1.0, 16)
label('AMPLIFIER AND FILTER  T2 T5 T8  R10 to R14', xu + 12.0, 9.0, 1.0, 12)
label('J702 COMB TEST  T7', XR - 12.0, J702_Y + 4.5, 0.8)
label('J703 AMP TEST  T8', XR - 12.0, J703_Y - 4.5, 0.8)
label('J704 TO AD8318  T9 T10', XR - 12.0, fl_out[1] - 4.5, 0.8)
label('C701 NORMAL', pad('C701', '1')[0] + 1.0, -2.2, 0.8)
label('C702 TEST', pad('C702', '1')[0] - 4.0, 4.2, 0.8, 12)
label('C705 NORMAL', pad('C705', '1')[0], 2.2, 0.8)
label('C706 TEST', pad('C706', '2')[0] - 3.5, -3.0, 0.8)
label('CONTROL  T6 T9 T10  R12 R15 R16', 22.0, YB - 9.5, 1.0, 16)
label('J601 to Nucleo, see firmware/README.md', 22.0, YB - 1.2, 0.8, 6)
p1x, p1y = pad('J601', '1')
label('pin 1', p1x - 3.0, p1y + 0.0, 0.8, 4)
label('J602 from AD8318', pad('J602', '1')[0] + 1.0, YB - 8.0, 0.8)
label('POWER  T5  R22', px0 + 8.0, YB - 6.5, 1.0)
label('+5V', pad('TP501', '1')[0], YB - 1.3, 0.8, 3)
label('GND', pad('TP502', '1')[0], YB - 1.3, 0.8, 3)
label('COUPON 9 PHASE SHIFTER  T3  R2 R3 R5 R6', 22.0, TT + 4.0, 1.0, 10)
label('J901 IN  T3', 6.0, cy - 7.0, 0.8)
label('J902 OUT  T3', piece1_r - 8.0, cy + 6.5, 0.8)
label('J903 STATES  T3', 10.0, TT + 10.0, 0.8)
label('FILTER COUPON  T2  R10 R11', (p2_l + p2_r) / 2, TT + 6.0, 1.0)
label('J911 IN  T2', p2_l + 6.0, YT - 2.0, 0.8)
label('J912 OUT  T2', p2_r - 8.0, YT - 30.0, 0.8)
label('THRU  T1  R18 R20', (p3_l + XR) / 2, YT - 11.0, 1.0)
label('J921  T1', p3_l + 6.0, YT - 1.5, 0.8)
label('J922  T1', XR - 8.0, YT - 1.5, 0.8)
label('WILKINSON COUPON  T4  R9', (p3_l + XR) / 2, TT + 4.0, 0.9)
label('J931 SUM  T4', p3_l + 6.0, yw + 6.0, 0.8)
label('J932  T4', XR - 8.0, yw - 10.0, 0.8)
label('J933  T4', XR - 8.0, yw + 10.0, 0.8)
vc = pcbnew.PCB_TEXT(board)
vc.SetText('V-CUT: break the coupon tab off here')
vc.SetLayer(pcbnew.User_1)
vc.SetTextSize(V(1.0, 1.0))
vc.SetPosition(V(XR / 2, YT - 0.8))
board.Add(vc)

# reference of every part
for ref in sorted(FPS):
    fp = FPS[ref]
    if ref.startswith(('MB', 'H')):
        continue
    t = fp.Reference()
    t.SetVisible(True)
    t.SetLayer(pcbnew.F_SilkS)
    t.SetTextSize(V(TEXT_SIZE, TEXT_SIZE))
    t.SetTextThickness(mm(0.12))
    t.SetTextAngleDegrees(0)
    t.SetKeepUpright(True)
    for it in fp.GraphicalItems():         # the library silk outlines stay; only text moves
        pass
    x, y = xy(fp.GetPosition())
    if not find_spot(t, x, y - 1.6, 9.0):
        if not find_spot(t, x, y - 1.2, 14.0):
            UNPLACED.append(ref)

# ---------------------------------------------------------------- fab note
dx1, dyd1, f1 = FAN_REPORT[(LEN['ref'], LEN['d90'])]
dx2, dyd2, f2 = FAN_REPORT[(LEN['ref'], LEN['d180'])]
NOTE = f"""BOARD B FAB NOTE (made by gen_pcb.py)
Stackup: 2 layers, FR-4 1.6 mm, er 4.4, 1 oz copper, both sides.
Bottom: solid ground. Top: RF and parts, ground pour 1 mm from all other copper,
stitched to the bottom with 0.3 mm vias on 0.6 mm pads.
Line table (every TLINE length is pad edge to pad edge):
  TLx01, TLx04  reference          W 3.26  L {LEN['ref']:.2f}
  TLx02         90 deg delay       W 3.26  L {LEN['d90']:.2f}  (arch, centre line)
  TLx05         180 deg delay      W 3.26  L {LEN['d180']:.2f}  (arch, centre line)
  TLx03         joint              W 3.26  L {LEN['mid']:.2f}
  TLx06         feed, all equal    W 3.26  L {LEN['feed']:.2f}
  TL801..808    Wilkinson arms     W 1.67  L {LEN['arm']:.2f}
  TL805, TL806  links              W 3.26  L {LEN['link']:.2f}
  TL921         thru coupon        W 3.26  L {LEN['thru']:.2f}
Open checks:
1. Switch pin fans: {SW_W} mm traces, {f1:.2f} mm (90 stage) and {f2:.2f} mm (180 stage)
   at each end of both paths, equal on both paths. Re-run the shifter sim with them.
2. Links: {EXT_LEN:.2f} mm of 50 ohm line added after TL805 and TL806 (equal) to reach
   the last Wilkinson. Rows {P} mm apart cannot be gathered with 12 + 10 mm.
3. Wilkinson arm ends {WK_D} mm apart, resistor on two short traces. Re-sim.
4. Filter 0.29 mm gap: confirm with the board maker.
5. U701 land pattern from the DQ1225 case drawing; pad length 0.60 mm is ours.
6. Coupon SMAs at the inner slots are fitted after the tab is broken off.
7. Control lines and +5 V are not routed yet (ratsnest).
"""
nt = pcbnew.PCB_TEXT(board)
nt.SetText(NOTE)
nt.SetLayer(pcbnew.Cmts_User)
nt.SetTextSize(V(1.2, 1.2))
nt.SetTextThickness(mm(0.15))
nt.SetHorizJustify(pcbnew.GR_TEXT_H_ALIGN_LEFT)
nt.SetVertJustify(pcbnew.GR_TEXT_V_ALIGN_TOP)
nt.SetPosition(V(XR + 8, TT))
board.Add(nt)

# ---------------------------------------------------------------- rules, fill, save
ds = board.GetDesignSettings()
ds.m_CopperEdgeClearance = mm(0.0)       # edge mount SMA pads end on the board edge
ds.m_MinClearance = mm(0.15)
ds.m_TrackMinWidth = mm(0.15)
ds.SetBoardThickness(mm(1.6))
filler = pcbnew.ZONE_FILLER(board)
filler.Fill(board.Zones())
# drop any ground via the pours do not reach on both sides (ones with a top trace need only the bottom)
ENDS = {xy(t.GetStart()) for t in board.GetTracks() if t.GetClass() == 'PCB_TRACK'} | \
       {xy(t.GetEnd()) for t in board.GetTracks() if t.GetClass() == 'PCB_TRACK'}
dropped = 0
for v in [t for t in board.GetTracks() if t.GetClass() == 'PCB_VIA']:
    pos = v.GetPosition()
    top = xy(pos) in ENDS or ZT.HitTestFilledArea(pcbnew.F_Cu, pos, 0)
    if not (top and ZB.HitTestFilledArea(pcbnew.B_Cu, pos, 0)):
        board.Remove(v)
        dropped += 1
filler.Fill(board.Zones())
pcbnew.SaveBoard(OUT, board)

with open(os.path.join(HERE, 'receive-board.kicad_dru'), 'w') as fh:
    fh.write('(version 1)\n'
             '(rule "pours off the edge" (constraint edge_clearance (min 0.3)) (condition "A.Type == \'Zone\'"))\n')
pro = os.path.join(HERE, 'receive-board.kicad_pro')
with open(pro) as fh:
    cfg = json.load(fh)
for nc in cfg['net_settings']['classes']:
    if nc['name'] == 'Default':
        nc['clearance'] = 0.15
sev = cfg['board']['design_settings']['rule_severities']
sev['courtyards_overlap'] = 'warning'        # coupon SMAs overhang the next coupon until the tab is cut
sev['npth_inside_courtyard'] = 'warning'     # mouse bites sit under those overhangs
with open(pro, 'w') as fh:
    json.dump(cfg, fh, indent=2, sort_keys=True)
    fh.write('\n')

print(f'board {XR:.1f} x {YB - YT:.1f} mm (main), tab {TAB_H:.0f} mm, panel {XR:.1f} x {YB - TT:.1f} mm')
print(f'fans: 90 stage dx_ref {dx1:.2f} dy_dly {dyd1:.2f} len {f1:.2f}; 180 stage {dx2:.2f} {dyd2:.2f} {f2:.2f}')
print(f'link extension {EXT_LEN:.2f} mm each; vias: fence {fence}, stitching {stitch}, dropped {dropped}')
print('labels not placed:', UNPLACED if UNPLACED else 'none')
