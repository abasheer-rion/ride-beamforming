"""Writes ride.kicad_sym: the parts KiCad does not ship.

TLINE   a designed microstrip line. It is a part, not a plain wire, so its two
        ends stay separate nets (a Wilkinson arm would otherwise short its
        resistor) and its width and length show on the schematic.
BPF     the printed 3 resonator coupled line filter.
SPDT    SKY13587-378LF.
LNA     PMA3-83LN+.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))


def prop(k, v, x, y, hide=False):
    h = '\n\t\t\t\t(hide yes)' if hide else ''
    return f'''\t\t(property "{k}" "{v}"
\t\t\t(at {x} {y} 0)
\t\t\t(effects
\t\t\t\t(font (size 1.27 1.27)){h}
\t\t\t)
\t\t)'''


def pin(num, name, x, y, ang, length=2.54, etype='passive', hide_name=False, hide=False):
    h = '\n\t\t\t\t(hide yes)' if hide else ''
    return f'''\t\t\t(pin {etype} line
\t\t\t\t(at {x} {y} {ang})
\t\t\t\t(length {length}){h}
\t\t\t\t(name "{name}" (effects (font (size 1.016 1.016))))
\t\t\t\t(number "{num}" (effects (font (size 1.016 1.016))))
\t\t\t)'''


def rect(x0, y0, x1, y1, fill='background'):
    return f'''\t\t\t(rectangle
\t\t\t\t(start {x0} {y0})
\t\t\t\t(end {x1} {y1})
\t\t\t\t(stroke (width 0.254) (type default))
\t\t\t\t(fill (type {fill}))
\t\t\t)'''


def poly(pts, fill='none'):
    xy = ' '.join(f'(xy {x} {y})' for x, y in pts)
    return f'''\t\t\t(polyline
\t\t\t\t(pts {xy})
\t\t\t\t(stroke (width 0.254) (type default))
\t\t\t\t(fill (type {fill}))
\t\t\t)'''


def symbol(name, ref, value, desc, body, pins, ref_y, val_y, extra_props=(), pin_names_hidden=False, fp='',
           pin_numbers_hidden=False):
    pn = '\t\t(pin_names (offset 0.508)' + (' (hide yes)' if pin_names_hidden else '') + ')'
    if pin_numbers_hidden:
        pn += '\n\t\t(pin_numbers (hide yes))'
    props = [prop('Reference', ref, 0, ref_y), prop('Value', value, 0, val_y),
             prop('Footprint', fp, 0, 0, True), prop('Datasheet', '~', 0, 0, True),
             prop('Description', desc, 0, 0, True)] + [prop(k, v, 0, 0, True) for k, v in extra_props]
    return f'''\t(symbol "{name}"
{pn}
\t\t(exclude_from_sim no)
\t\t(in_bom yes)
\t\t(on_board yes)
{chr(10).join(props)}
\t\t(symbol "{name}_0_1"
{chr(10).join(body)}
\t\t)
\t\t(symbol "{name}_1_1"
{chr(10).join(pins)}
\t\t)
\t)'''


def build(spdt_pins, lna_pins):
    syms = []
    # TLINE: 10.16 wide body, pins on 2.54 grid either side
    syms.append(symbol('TLINE', 'TL', 'TLINE', 'Designed microstrip line, layout copies width and length exactly',
                       [rect(-3.81, 1.016, 3.81, -1.016)],
                       [pin('1', 'A', -6.35, 0, 0, hide_name=True), pin('2', 'B', 6.35, 0, 180, hide_name=True)],
                       2.54, -2.54, pin_names_hidden=True))
    # BPF
    syms.append(symbol('BPF', 'FL', 'BPF', 'Printed coupled line bandpass filter',
                       [rect(-5.08, 3.81, 5.08, -3.81),
                        poly([(-3.81, -1.27), (-2.54, -1.27), (-1.27, 1.27), (1.27, 1.27), (2.54, -1.27), (3.81, -1.27)])],
                       [pin('1', 'IN', -7.62, 0, 0), pin('2', 'OUT', 7.62, 0, 180)],
                       6.35, -6.35, pin_names_hidden=True))
    # SPDT: pins given as (num, name, x, y, angle, type)
    syms.append(symbol('SKY13587-378LF', 'U', 'SKY13587-378LF', 'SPDT RF switch 0.1-6 GHz',
                       [rect(-7.62, 12.7, 7.62, -17.78)],
                       [pin(n, nm, x, y, a, etype=t) for (n, nm, x, y, a, t) in spdt_pins],
                       17.78, 15.24, fp='RF:Skyworks_SKY13351_378LF'))
    seen = set()   # stacked pins: the first one at a point shows, the rest hide under it
    syms.append(symbol('PMA3-83LN+', 'U', 'PMA3-83LN+', 'Low noise amplifier 0.5-8 GHz',
                       [poly([(-5.08, 5.08), (-5.08, -5.08), (5.08, 0), (-5.08, 5.08)], 'background')],
                       [pin(n, nm, x, y, a, etype=t, hide=(x, y) in seen or seen.add((x, y)) is not None)
                        for (n, nm, x, y, a, t) in lna_pins],
                       10.16, 7.62, pin_names_hidden=True, pin_numbers_hidden=True))
    with open(os.path.join(HERE, 'ride.kicad_sym'), 'w') as f:
        f.write('(kicad_symbol_lib\n\t(version 20241209)\n\t(generator "ride_make_lib")\n\t(generator_version "9.0")\n')
        f.write('\n'.join(syms))
        f.write('\n)\n')
