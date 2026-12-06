"""Checks the exported netlist against how the board is meant to be wired.

kicad-cli sch export netlist receive-board.kicad_sch -o build/receive-board.net
python3 check_netlist.py build/receive-board.net
"""
import sys
from collections import defaultdict

from sexpr import find, parse, unq

net = parse(open(sys.argv[1]).read())
nets = {}
for n in find(find(net, 'nets')[0], 'net'):
    name = unq(find(n, 'name')[0][1]).lstrip('/')
    nets[name] = {(unq(find(x, 'ref')[0][1]), unq(find(x, 'pin')[0][1])) for x in find(n, 'node')}
where = {}
for name, nodes in nets.items():
    for nd in nodes:
        where[nd] = name

fails = []


def same(*nodes):
    names = {where.get(n) for n in nodes}
    if len(names) != 1 or None in names:
        fails.append(('should share a net', nodes, names))


def apart(a, b):
    if where.get(a) == where.get(b):
        fails.append(('should be separate', a, b, where.get(a)))


for ch in ['1', '2', '3', '4', '9']:
    U = [f'U{ch}0{k}' for k in range(1, 5)]
    C = lambda k: f'C{ch}{k:02d}'
    T = lambda k: f'TL{ch}{k:02d}'
    same((f'J{ch}01', '1'), (C(1), '1'))
    same((C(1), '2'), (U[0], '5'))
    # 90 stage: OUTPUT1 ref, OUTPUT2 delay on the first switch, swapped on the second (parts.py)
    same((U[0], '1'), (C(2), '1')); same((C(2), '2'), (T(1), '1')); same((T(1), '2'), (U[1], '3'))
    same((U[0], '3'), (C(3), '1')); same((C(3), '2'), (T(2), '1')); same((T(2), '2'), (U[1], '1'))
    same((U[1], '5'), (C(4), '1')); same((C(4), '2'), (T(3), '1')); same((T(3), '2'), (U[2], '5'))
    same((U[2], '1'), (C(5), '1')); same((C(5), '2'), (T(4), '1')); same((T(4), '2'), (U[3], '3'))
    same((U[2], '3'), (C(6), '1')); same((C(6), '2'), (T(5), '1')); same((T(5), '2'), (U[3], '1'))
    same((U[3], '5'), (C(7), '1'))
    # both switches of a stage on the same control lines: first VCTL1 = A, VCTL2 = B, second swapped
    for st, (a, b) in (('90', (0, 1)), ('180', (2, 3))):
        same((U[a], '6'), (U[b], '4'))
        same((U[a], '4'), (U[b], '6'))
        apart((U[a], '6'), (U[a], '4'))
        if where.get((U[a], '6')) != f'CPN9_{st}A' and where.get((U[a], '6')) != f'CH{ch}_{st}A':
            fails.append(('control net name', U[a], where.get((U[a], '6'))))
    for u in U:
        same((u, '2'), ('J601', '19'))      # ground
    # every one of the 8 bypass caps sits on a control net, other end ground
    for k in range(31, 39):
        if 'A' not in where.get((C(k), '1'), '') and 'B' not in where.get((C(k), '1'), ''):
            fails.append(('bypass cap not on control', C(k)))
        same((C(k), '2'), ('J601', '19'))
    if ch != '9':
        same((C(7), '2'), (T(6), '1'))
        same((T(6), '2'), (('R801', '1') if ch == '1' else ('R801', '2') if ch == '2' else ('R803', '1') if ch == '3' else ('R803', '2')))

# Wilkinsons: the resistor ends are the arm ends, never the common node
for r, t in (('R801', 801), ('R803', 803), ('R807', 807), ('R931', 931)):
    same((r, '1'), (f'TL{t}', '2')); same((r, '2'), (f'TL{t + 1}', '2'))
    same((f'TL{t}', '1'), (f'TL{t + 1}', '1'))
    apart((r, '1'), (r, '2')); apart((r, '1'), (f'TL{t}', '1'))
same(('TL801', '1'), ('TL805', '1')); same(('TL805', '2'), ('R807', '1'))
same(('TL803', '1'), ('TL806', '1')); same(('TL806', '2'), ('R807', '2'))
same(('TL807', '1'), ('C701', '1'), ('C702', '1'))
same(('C701', '2'), ('U701', '2'), ('L701', '1'))
same(('U701', '8'), ('L702', '1'), ('C705', '1'), ('C706', '1'))
same(('L702', '2'), ('C703', '1'), ('C704', '1'), ('R701', '1'))
same(('R701', '2'), ('J601', '18'), ('C501', '1'))
same(('C705', '2'), ('FL701', '1'))
same(('FL701', '2'), ('J704', '1'))
same(('J601', '17'), ('J602', '1'))
for k, line in enumerate(f'CH{e}_{s}' for e in range(1, 5) for s in ('90A', '90B', '180A', '180B')):
    if where.get(('J601', str(k + 1))) != line:
        fails.append(('header pin', k + 1, where.get(('J601', str(k + 1))), 'want', line))

single = [n for n, nodes in nets.items() if len(nodes) == 1 and not n.startswith('unconnected')]
for n in single:
    fails.append(('net with one pin', n, nets[n]))

print(f'{len(nets)} nets checked, {len(fails)} problems')
for f in fails:
    print(' ', f)
sys.exit(1 if fails else 0)
