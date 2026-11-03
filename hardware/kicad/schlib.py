"""Builds a KiCad 10 schematic from Python: symbols, wires, labels, notes.

Everything is placed on the 1.27 mm grid. Each pin gets either a straight wire
to its neighbour or a short stub ending in a net label, so no wire ever
crosses another and no label sits on a symbol.
"""
import math
import os
import uuid as _uuid

from sexpr import dump, find, parse, q, unq

KICAD_SYM = '/Applications/KiCad.app/Contents/SharedSupport/symbols'
HERE = os.path.dirname(os.path.abspath(__file__))
G = 1.27


def snap(v):
    return round(round(v / G) * G, 4)


def uid(seed):
    return str(_uuid.uuid5(_uuid.NAMESPACE_URL, 'ride-beamforming/' + seed))


class Library:
    def __init__(self):
        self.cache = {}
        self.files = {}

    def _file(self, lib):
        if lib not in self.files:
            path = os.path.join(HERE, lib + '.kicad_sym') if lib == 'ride' else os.path.join(KICAD_SYM, lib + '.kicad_sym')
            self.files[lib] = parse(open(path, encoding='utf-8').read())
        return self.files[lib]

    def get(self, lib_id):
        if lib_id in self.cache:
            return self.cache[lib_id]
        lib, name = lib_id.split(':')
        root = self._file(lib)
        node = next(s for s in find(root, 'symbol') if unq(s[1]) == name)
        ext = find(node, 'extends')
        if ext:
            base = next(s for s in find(root, 'symbol') if unq(s[1]) == unq(ext[0][1]))
            node = [x for x in base]
            node[1] = q(name)
            node = [x if not (isinstance(x, list) and x and x[0] == 'symbol')
                    else ['symbol', q(unq(x[1]).replace(unq(ext[0][1]), name))] + x[2:] for x in node]
        emb = [x for x in node]
        emb[1] = q(lib_id)
        pins = {}
        for unit in find(node, 'symbol'):
            for p in find(unit, 'pin'):
                at = find(p, 'at')[0]
                name_ = unq(find(p, 'name')[0][1])
                num = unq(find(p, 'number')[0][1])
                info = (float(at[1]), float(at[2]), float(at[3]) if len(at) > 3 else 0.0, name_, num)
                pins.setdefault(num, info)
                pins.setdefault('name:' + name_, info)
        self.cache[lib_id] = (emb, pins)
        return self.cache[lib_id]


def _xf(px, py, rot, mirror):
    if mirror == 'y':
        px = -px
    elif mirror == 'x':
        py = -py
    r = math.radians(rot)
    x = px * math.cos(r) - py * math.sin(r)
    y = px * math.sin(r) + py * math.cos(r)
    return x, y


class Part:
    def __init__(self, sch, lib_id, ref, value, x, y, rot, mirror, fields, footprint, in_bom, on_board, hide_value,
                 dnp=False):
        self.sch, self.lib_id, self.ref, self.value, self.dnp = sch, lib_id, ref, value, dnp
        self.x, self.y, self.rot, self.mirror = snap(x), snap(y), rot, mirror
        self.fields = fields or {}
        self.footprint, self.in_bom, self.on_board, self.hide_value = footprint, in_bom, on_board, hide_value
        self.emb, self.pins = sch.lib.get(lib_id)

    def pin(self, key):
        """Sheet position of a pin and its outward direction (unit vector)."""
        info = self.pins.get(str(key)) or self.pins['name:' + str(key)]
        px, py, ang = info[0], info[1], info[2]
        dx, dy = _xf(px, py, self.rot, self.mirror)
        # pin angle points from the connection end toward the body; outward is opposite
        ox, oy = _xf(math.cos(math.radians(ang + 180)), math.sin(math.radians(ang + 180)), self.rot, self.mirror)
        return (snap(self.x + dx), snap(self.y - dy)), (round(ox), round(-oy))

    def pin_numbers(self):
        return sorted({v[4] for k, v in self.pins.items() if not k.startswith('name:')}, key=lambda s: (len(s), s))


class Schematic:
    def __init__(self, title, paper='A1', project='ride-receive-board'):
        self.title, self.paper, self.project = title, paper, project
        self.lib = Library()
        self.parts, self.wires, self.labels, self.texts, self.rects, self.ncs = [], [], [], [], [], []
        self.used = set()
        self.root = uid('root/' + title)

    def add(self, lib_id, ref, value, x, y, rot=0, mirror=None, fields=None, footprint='',
            in_bom=True, on_board=True, hide_value=False, dnp=False):
        p = Part(self, lib_id, ref, value, x, y, rot, mirror, fields, footprint, in_bom, on_board, hide_value, dnp)
        self.parts.append(p)
        self.used.add(lib_id)
        return p

    def wire(self, a, b):
        a, b = (snap(a[0]), snap(a[1])), (snap(b[0]), snap(b[1]))
        assert a[0] == b[0] or a[1] == b[1], ('wires must be straight', a, b)
        if a != b:
            self.wires.append((a, b))

    def join(self, pa, ka, pb, kb):
        """Straight wire between two pins that line up."""
        self.wire(pa.pin(ka)[0], pb.pin(kb)[0])

    def label(self, part, key, net, stub=2.54):
        (x, y), (ox, oy) = part.pin(key)
        end = (snap(x + ox * stub), snap(y + oy * stub))
        self.wire((x, y), end)
        ang = {(1, 0): 0, (-1, 0): 180, (0, -1): 90, (0, 1): 270}[(ox, oy)]
        self.labels.append((net, end, ang))
        return end

    def power(self, part, key, lib_id, stub=2.54):
        """Stub out of a pin and put a power symbol (GND, +5V) on its end."""
        (x, y), (ox, oy) = part.pin(key)
        end = (snap(x + ox * stub), snap(y + oy * stub))
        self.wire((x, y), end)
        self.npwr = getattr(self, 'npwr', 0) + 1
        rot = 180 if (lib_id != 'power:GND' and oy == 1) or (lib_id == 'power:GND' and oy == -1) else 0
        self.add(lib_id, '#PWR%03d' % self.npwr, lib_id.split(':')[1], end[0], end[1], rot=rot,
                 hide_value=lib_id == 'power:GND', fields={'ref_at': (end[0], end[1] + 10)})
        return end

    def gnd(self, part, key, stub=2.54):
        return self.power(part, key, 'power:GND', stub)

    def nc(self, part, key):
        self.ncs.append(part.pin(key)[0])

    def text(self, s, x, y, size=1.27, bold=False):
        self.texts.append((s, snap(x), snap(y), size, bold))

    def frame(self, x0, y0, x1, y1, title=None):
        self.rects.append((snap(x0), snap(y0), snap(x1), snap(y1)))
        if title:
            self.text(title, x0 + 2.54, y0 + 3.81, 2.0, True)

    # ------------------------------------------------------------------
    def _font(self, size, bold=False, justify=None, hide=False):
        f = ['font', ['size', str(size), str(size)]]
        if bold:
            f.append(['bold', 'yes'])
        e = ['effects', f]
        if justify:
            e.append(['justify'] + justify.split())
        if hide:
            e.append(['hide', 'yes'])
        return e

    def _prop(self, k, v, x, y, hide=False, size=1.27, rot=0):
        return ['property', q(k), q(v), ['at', str(x), str(y), str(rot)], self._font(size, hide=hide)]

    def _symbol(self, p):
        node = ['symbol', ['lib_id', q(p.lib_id)], ['at', str(p.x), str(p.y), str(p.rot)]]
        if p.mirror:
            node.append(['mirror', p.mirror])
        node += [['unit', '1'], ['exclude_from_sim', 'no'], ['in_bom', 'yes' if p.in_bom else 'no'],
                 ['on_board', 'yes' if p.on_board else 'no'], ['dnp', 'yes' if p.dnp else 'no'], ['uuid', q(uid('sym/' + p.ref))]]
        vertical = p.rot in (90, 270)
        rx, ry = (p.x + 3.81, p.y - 1.27) if vertical else (p.x, p.y - 6.35)
        vx, vy = (p.x + 3.81, p.y + 1.27) if vertical else (p.x, p.y + 6.35)
        if 'ref_at' in p.fields:
            rx, ry = p.fields.pop('ref_at')
        if 'val_at' in p.fields:
            vx, vy = p.fields.pop('val_at')
        just = 'left' if (vertical or p.fields.pop('left', False)) else None
        fa = p.rot if vertical else 0
        r = self._prop('Reference', p.ref, snap(rx), snap(ry), hide=p.ref.startswith('#'), rot=fa)
        v = self._prop('Value', p.value, snap(vx), snap(vy), hide=p.hide_value, rot=fa)
        if just:
            r[-1].append(['justify', 'left'])
            v[-1].append(['justify', 'left'])
        node += [r, v, self._prop('Footprint', p.footprint, p.x, p.y, hide=True),
                 self._prop('Datasheet', p.fields.pop('Datasheet', '~'), p.x, p.y, hide=True)]
        for k, val in p.fields.items():
            node.append(self._prop(k, val, p.x, p.y, hide=True))
        for n in p.pin_numbers():
            node.append(['pin', q(n), ['uuid', q(uid('pin/' + p.ref + '/' + n))]])
        node.append(['instances', ['project', q(self.project), ['path', q('/' + self.root), ['reference', q(p.ref)], ['unit', '1']]]])
        return node

    def write(self, path):
        out = ['kicad_sch', ['version', '20250114'], ['generator', q('eeschema')], ['generator_version', q('9.0')],
               ['uuid', q(self.root)], ['paper', q(self.paper)],
               ['title_block', ['title', q(self.title)], ['rev', q('A')], ['company', q('UT Dallas RIDE, Fall 2026')]]]
        out.append(['lib_symbols'] + [self.lib.get(i)[0] for i in sorted(self.used)])
        for (s, x, y, size, bold) in self.texts:
            out.append(['text', q(s), ['exclude_from_sim', 'no'], ['at', str(x), str(y), '0'],
                        self._font(size, bold, 'left top'), ['uuid', q(uid('text/%s/%s/%s' % (x, y, s[:20])))]])
        for (x0, y0, x1, y1) in self.rects:
            out.append(['rectangle', ['start', str(x0), str(y0)], ['end', str(x1), str(y1)],
                        ['stroke', ['width', '0.254'], ['type', 'dash']], ['fill', ['type', 'none']],
                        ['uuid', q(uid('rect/%s/%s' % (x0, y0)))]])
        for i, (a, b) in enumerate(self.wires):
            out.append(['wire', ['pts', ['xy', str(a[0]), str(a[1])], ['xy', str(b[0]), str(b[1])]],
                        ['stroke', ['width', '0'], ['type', 'solid']], ['uuid', q(uid('wire/%d/%s/%s' % (i, a, b)))]])
        for i, (net, (x, y), ang) in enumerate(self.labels):
            j = 'left bottom' if ang in (0, 90) else 'right bottom'
            out.append(['label', q(net), ['at', str(x), str(y), str(ang)], self._font(1.27, justify=j),
                        ['uuid', q(uid('label/%d/%s' % (i, net)))]])
        for (x, y) in self.ncs:
            out.append(['no_connect', ['at', str(x), str(y)], ['uuid', q(uid('nc/%s/%s' % (x, y)))]])
        for p in self.parts:
            out.append(self._symbol(p))
        out.append(['sheet_instances', ['path', q('/'), ['page', q('1')]]])
        out.append(['embedded_fonts', 'no'])
        with open(path, 'w', encoding='utf-8') as f:
            f.write(dump(out) + '\n')
