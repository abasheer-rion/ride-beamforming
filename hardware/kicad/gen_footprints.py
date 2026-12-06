"""Writes the footprints in ride.pretty that the board needs. Called from gen_pcb.py.

Plain Python, no KiCad import, so the output is the same on every run.

  TL_W*_L*            microstrip lines. The copper is two half length pads joined in the
                      middle (a net tie), so the line joins two nets without a short error.
                      The 9.90 and 16.80 mm delay lines are bent into a shallow arch: their
                      centre line length is still the table length.
  SKY13587_378LF      the switch, copied from KiCad's RF:Skyworks_SKY13351_378LF. Its pad 2 already
                      carries the ground paddle strip of the SKY13587 data sheet, Fig. 12.
  MiniCircuits_DQ1225 PMA3-83LN+ land pattern, from the Mini-Circuits case DQ1225 drawing.
  BPF_3res_10pct      3 resonator edge coupled filter on our FR 4.
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(HERE, 'ride.pretty')
KICAD_FP = '/Applications/KiCad.app/Contents/SharedSupport/footprints'

# delay lines bent into an arch: (lead in each end, half the end to end span), all in mm
ARCH = {9.90: (0.5, 3.6), 16.80: (0.5, 4.6)}


def f(v):
    return f'{v:.4f}'.rstrip('0').rstrip('.') if abs(v) > 1e-9 else '0'


def head(name, descr, attr='smd exclude_from_pos_files exclude_from_bom', ref_y=-2.8, val_y=2.8, extra=''):
    return (f'(footprint "{name}"\n\t(version 20241229)\n\t(generator "ride_gen")\n\t(layer "F.Cu")\n'
            f'\t(descr "{descr}")\n'
            f'\t(property "Reference" "REF**" (at 0 {f(ref_y)} 0) (layer "F.SilkS") '
            f'(effects (font (size 0.8 0.8) (thickness 0.12))))\n'
            f'\t(property "Value" "{name}" (at 0 {f(val_y)} 0) (layer "F.Fab") '
            f'(effects (font (size 0.6 0.6) (thickness 0.1))))\n'
            f'\t(attr {attr})\n{extra}')


def poly_pad(num, pts, anchor):
    ax, ay = anchor
    rel = ' '.join(f'(xy {f(x - ax)} {f(y - ay)})' for x, y in pts)
    return (f'\t(pad "{num}" smd custom (at {f(ax)} {f(ay)}) (size 0.2 0.2) (layers "F.Cu")\n'
            f'\t\t(options (clearance outline) (anchor rect))\n'
            f'\t\t(primitives (gr_poly (pts {rel}) (width 0) (fill yes))))\n')


def thick_outline(path, w):
    """Outline of a polyline of width w with square ends and mitred bends."""
    def norm(a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy)
        return -dy / n, dx / n
    left, right = [], []
    for i, p in enumerate(path):
        if i == 0:
            nx, ny = norm(path[0], path[1])
            k = 1.0
        elif i == len(path) - 1:
            nx, ny = norm(path[-2], path[-1])
            k = 1.0
        else:
            n1, n2 = norm(path[i - 1], p), norm(p, path[i + 1])
            sx, sy = n1[0] + n2[0], n1[1] + n2[1]
            s = math.hypot(sx, sy)
            nx, ny = sx / s, sy / s
            k = 1.0 / (nx * n1[0] + ny * n1[1])
        left.append((p[0] + nx * w / 2 * k, p[1] + ny * w / 2 * k))
        right.append((p[0] - nx * w / 2 * k, p[1] - ny * w / 2 * k))
    return left, right


def arch_path(length):
    lead, half = ARCH[length]
    arm = (length - 2 * lead) / 2
    h = math.sqrt(arm ** 2 - (half - lead) ** 2)
    return [(-half, 0), (-half + lead, 0), (0, -h), (half - lead, 0), (half, 0)], h


def tline(w, length):
    name = f'TL_W{w:.2f}_L{length:.2f}'
    if length in ARCH:
        path, h = arch_path(length)
        descr = (f'Microstrip line, width {w} mm, centre line length {length} mm pad edge to pad edge, '
                 f'bent into an arch {h:.2f} mm high so both lines of a stage meet the same switch. '
                 'Copper is the whole line, two half pads joined as a net tie.')
    else:
        path = [(-length / 2, 0), (0, 0), (length / 2, 0)]
        descr = (f'Microstrip line, width {w} mm, length {length} mm, pad edge to pad edge. '
                 'Copper is the whole line, two half pads joined as a net tie.')
    mid = len(path) // 2
    left, right = thick_outline(path, w)
    half1 = left[:mid + 1] + right[:mid + 1][::-1]
    half2 = left[mid:] + right[mid:][::-1]
    a1 = ((path[0][0] + path[1][0]) / 2, 0) if length not in ARCH else (path[0][0] + 0.25, 0)
    a2 = ((path[-1][0] + path[-2][0]) / 2, 0) if length not in ARCH else (path[-1][0] - 0.25, 0)
    if length not in ARCH:
        a1, a2 = (path[0][0] + 0.5, 0), (path[-1][0] - 0.5, 0)
    top = min(y for _, y in left + right)
    s = head(name, descr, ref_y=top - 0.9, val_y=w / 2 + 0.9,
             extra='\t(net_tie_pad_groups "1,2")\n')
    s += poly_pad('1', half1, a1) + poly_pad('2', half2, a2)
    s += ''.join(f'\t(fp_line (start {f(a[0])} {f(a[1])}) (end {f(b[0])} {f(b[1])}) '
                 f'(stroke (width 0.05) (type solid)) (layer "F.Fab"))\n' for a, b in zip(path, path[1:]))
    return name, s + ')\n'


def switch():
    src = open(os.path.join(KICAD_FP, 'RF.pretty', 'Skyworks_SKY13351_378LF.kicad_mod')).read()
    src = src.replace('(footprint "Skyworks_SKY13351_378LF"', '(footprint "SKY13587_378LF"', 1)
    src = src.replace('(property "Value" "Skyworks_SKY13351_378LF"', '(property "Value" "SKY13587_378LF"', 1)
    src = src.replace('(descr "', '(descr "SKY13587-378LF, same MLPD 1x1 mm land pattern as SKY13351-378LF. '
                      'Pad 2 includes the ground paddle strip (exposed soldering area, 0.13 mm right of centre) '
                      'of the SKY13587 data sheet Fig. 12; it must be soldered to ground. From KiCad ', 1)
    return 'SKY13587_378LF', src


def dq1225():
    """Mini-Circuits case DQ1225 suggested layout: 12 pads 0.25 mm wide on 0.51 mm pitch, 3 per side,
    paddle 1.52 mm square, 3.23 mm max over the pads. The pad length is not given on the drawing;
    we take 0.60 mm, which keeps the 3.23 mm outer size and leaves 0.26 mm to the paddle."""
    name = 'MiniCircuits_DQ1225'
    s = head(name, 'Mini-Circuits case DQ1225 (PMA3-83LN+), 3x3 mm, 12 pads 0.51 mm pitch, paddle 1.52 mm. '
                   'From the DQ1225 case drawing suggested layout; pad length 0.60 mm is our choice.',
             attr='smd', ref_y=-2.6, val_y=2.6)
    pitch, pw, pl, outer = 0.51, 0.25, 0.60, 3.23 / 2
    c = outer - pl / 2
    n = 1
    for side in range(4):          # left top to bottom, bottom left to right, right bottom to top, top
        for k in (-1, 0, 1):
            if side == 0:
                x, y, sx, sy = -c, k * pitch, pl, pw
            elif side == 1:
                x, y, sx, sy = k * pitch, c, pw, pl
            elif side == 2:
                x, y, sx, sy = c, -k * pitch, pl, pw
            else:
                x, y, sx, sy = -k * pitch, -c, pw, pl
            s += (f'\t(pad "{n}" smd roundrect (at {f(x)} {f(y)}) (size {f(sx)} {f(sy)}) '
                  f'(layers "F.Cu" "F.Mask" "F.Paste") (roundrect_rratio 0.2))\n')
            n += 1
    s += '\t(pad "13" smd rect (at 0 0) (size 1.52 1.52) (layers "F.Cu" "F.Mask"))\n'
    for px in (-0.38, 0.38):
        for py in (-0.38, 0.38):
            s += f'\t(pad "" smd rect (at {f(px)} {f(py)}) (size 0.6 0.6) (layers "F.Paste"))\n'
    s += '\t(fp_rect (start -1.5 -1.5) (end 1.5 1.5) (stroke (width 0.1) (type solid)) (fill no) (layer "F.Fab"))\n'
    s += '\t(fp_rect (start -1.9 -1.9) (end 1.9 1.9) (stroke (width 0.05) (type solid)) (fill no) (layer "F.CrtYd"))\n'
    s += '\t(fp_circle (center -2.05 -1.2) (end -1.9 -1.2) (stroke (width 0.15) (type solid)) (fill yes) (layer "F.SilkS"))\n'
    return name, s + ')\n'


# filter: four coupled sections, widths and gaps from the report, each section 6.59 mm long
BPF_W = [2.18, 2.93, 2.93, 2.18]
BPF_G = [0.29, 1.42, 1.42, 0.29]
BPF_L = 6.59
BPF_STUB = 2.0      # 50 ohm stub, plus 0.4 mm at the strip width before the coupled section
W50 = 3.26


def bpf_geometry():
    """Strips as (x0, x1, y_centre, width, owner). owner 1 and 2 are the feed strips (pads),
    0 a floating resonator half. Section k runs from x = k L to (k + 1) L; its lower strip is
    the line before, its upper strip the next one, gap g_k between them. The first resonator's
    two halves line up on their lower edges and the last one's on their upper edges, so the
    width step never brings a corner closer than 0.29 mm to the feed lines. Origin: middle."""
    w, g, L = BPF_W, BPF_G, BPF_L
    feed = (0.0, w[0])                       # (centre, width), y grows down
    r1a = (-w[0] / 2 - g[0] - w[0] / 2, w[0])
    r1b = (r1a[0] + w[0] / 2 - w[1] / 2, w[1])
    r2a = (r1b[0] - w[1] / 2 - g[1] - w[1] / 2, w[1])
    r2b = r2a
    r3a = (r2b[0] - w[2] / 2 - g[2] - w[2] / 2, w[2])
    r3b = (r3a[0] - w[2] / 2 + w[3] / 2, w[3])
    out = (r3b[0] - w[3] / 2 - g[3] - w[3] / 2, w[3])
    pairs = [(feed, r1a), (r1b, r2a), (r2b, r3a), (r3b, out)]
    strips = []
    for k, (lo, up) in enumerate(pairs):
        strips.append((k * L, (k + 1) * L, lo[0], lo[1], 1 if k == 0 else 0))
        strips.append((k * L, (k + 1) * L, up[0], up[1], 2 if k == 3 else 0))
    cx, cy = 2 * L, out[0] / 2
    return [(a - cx, b - cx, yc - cy, wd, o) for a, b, yc, wd, o in strips], -cy


def bpf():
    name = 'BPF_3res_10pct'
    strips, dy = bpf_geometry()
    x_in, x_out = -2 * BPF_L - BPF_STUB, 2 * BPF_L + BPF_STUB
    s = head(name, '3 resonator 10 percent edge coupled filter at 5.8 GHz on FR 4 1.6 mm, er 4.4. '
                   'Sections 6.59 mm, widths 2.18 2.93 2.93 2.18 mm, gaps 0.29 1.42 1.42 0.29 mm, '
                   '50 ohm 3.26 mm stubs to pads 1 and 2. Source: reports/latex/report.tex, '
                   'experiments/bandpass-filter-em.csv. Check the 0.29 mm gap with the board maker.',
             ref_y=-dy - 3.5, val_y=dy + 3.5)
    # pad 1: input stub plus the first strip; pad 2: last strip plus the output stub
    for num in (1, 2):
        x0, x1, yc, w, _ = next(t for t in strips if t[4] == num)
        if num == 1:
            pts = [(x_in, yc - W50 / 2), (x0 - 0.4, yc - W50 / 2), (x0 - 0.4, yc - w / 2), (x1, yc - w / 2),
                   (x1, yc + w / 2), (x0 - 0.4, yc + w / 2), (x0 - 0.4, yc + W50 / 2), (x_in, yc + W50 / 2)]
            anchor = (x_in + 0.5, yc)
        else:
            pts = [(x0, yc - w / 2), (x1 + 0.4, yc - w / 2), (x1 + 0.4, yc - W50 / 2), (x_out, yc - W50 / 2),
                   (x_out, yc + W50 / 2), (x1 + 0.4, yc + W50 / 2), (x1 + 0.4, yc + w / 2), (x0, yc + w / 2)]
            anchor = (x_out - 0.5, yc)
        s += poly_pad(str(num), pts, anchor)
    # the three resonators: two halves each, stepped width, no net
    for a, b, yc, w, o in strips:
        if o == 0:
            s += (f'\t(fp_rect (start {f(a)} {f(yc - w / 2)}) (end {f(b)} {f(yc + w / 2)}) '
                  f'(stroke (width 0) (type solid)) (fill yes) (layer "F.Cu"))\n')
    # keep the pour out of the filter
    ys = [yc for _, _, yc, _, _ in strips]
    x0, x1, y0, y1 = -2 * BPF_L - 0.2, 2 * BPF_L + 0.2, min(ys) - 2.6, max(ys) + 2.6
    s += ('\t(zone (net 0) (net_name "") (layer "F.Cu") (hatch edge 0.5) (connect_pads (clearance 0))\n'
          '\t\t(min_thickness 0.25) (keepout (tracks allowed) (vias not_allowed) (pads allowed) '
          '(copperpour not_allowed) (footprints allowed))\n'
          f'\t\t(fill (thermal_gap 0.5) (thermal_bridge_width 0.5))\n'
          f'\t\t(polygon (pts (xy {f(x0)} {f(y0)}) (xy {f(x1)} {f(y0)}) (xy {f(x1)} {f(y1)}) (xy {f(x0)} {f(y1)}))))\n')
    s += (f'\t(fp_rect (start {f(x_in)} {f(y0)}) (end {f(x_out)} {f(y1)}) (stroke (width 0.05) (type solid)) '
          f'(fill no) (layer "F.CrtYd"))\n')
    return name, s + ')\n'


def write_all(lines):
    """lines: set of (width, length) for every TLINE footprint the netlist asks for."""
    out = [tline(w, l) for w, l in sorted(lines)] + [switch(), dq1225(), bpf()]
    for name, text in out:
        with open(os.path.join(LIB, name + '.kicad_mod'), 'w') as fh:
            fh.write(text)
    return [n for n, _ in out]


if __name__ == '__main__':
    print(write_all({(3.26, 3.0), (3.26, 5.0), (3.26, 9.9), (3.26, 16.8), (3.26, 10.0), (3.26, 12.0),
                     (3.26, 25.0), (1.67, 6.74)}))
