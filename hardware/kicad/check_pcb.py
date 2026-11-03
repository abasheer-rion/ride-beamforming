"""Checks receive-board.kicad_pcb against the netlist: every net is on the board and every
pad carries the net the schematic gives it. Run with KiCad's Python:
  $K hardware/kicad/check_pcb.py build/receive-board.net
"""
import os
import sys

import pcbnew

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sexpr import find, parse, unq  # noqa: E402

net = parse(open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'build', 'receive-board.net')).read())
want = {}
for n in find(find(net, 'nets')[0], 'net'):
    name = unq(find(n, 'name')[0][1])
    for x in find(n, 'node'):
        want[(unq(find(x, 'ref')[0][1]), unq(find(x, 'pin')[0][1]))] = name
refs = {unq(find(c, 'ref')[0][1]) for c in find(find(net, 'components')[0], 'comp')}

board = pcbnew.LoadBoard(os.path.join(HERE, 'receive-board.kicad_pcb'))
on_board = {str(k) for k in board.GetNetsByName().keys()}
fails = []
for name in sorted(set(want.values())):
    if name not in on_board:
        fails.append(('net missing from board', name))
have = {}
fps = {fp.GetReference(): fp for fp in board.GetFootprints()}
for ref in sorted(refs - set(fps)):
    fails.append(('part missing from board', ref))
for ref, fp in fps.items():
    for p in fp.Pads():
        if p.GetNumber():
            have[(ref, p.GetNumber())] = p.GetNetname()
for node, name in sorted(want.items()):
    got = have.get(node)
    if got != name and not (name.startswith('unconnected') and got in ('', name)):
        fails.append(('pad net', node, 'want', name, 'got', got))
for node, got in sorted(have.items()):
    if node[0] in refs and node not in want and got:
        fails.append(('pad on a net the schematic leaves open', node, got))
print(f'{len(set(want.values()))} nets, {len(want)} pins checked, {len(fails)} problems')
for f in fails:
    print(' ', f)
sys.exit(1 if fails else 0)
