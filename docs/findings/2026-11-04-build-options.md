# Build options: JLCPCB multilayer or a lab made single layer board

Nov 4, 2026

The lab can only make single layer boards. Everything so far assumed microstrip over a
ground plane on 1.6 mm FR 4. We designed and compared three ways out. Script
`matlab/build_options.m`, CSVs `experiments/build-options-*.csv`, plot
`results/build_options.png`. Circuit models only (RF Toolbox).

- **M4**: JLCPCB 4 layer, stackup JLC04161H-7628. Lines on L1, ground on L2. From
  jlcpcb.com/impedance: 7628 prepreg 0.2104 mm with er 4.4, core 1.065 mm with er 4.6,
  outer copper 35 um, inner 15.2 um.
- **M2**: JLCPCB 2 layer, 0.8 mm FR 4, er 4.6 (the core value JLCPCB lists).
- **S**: lab made single layer. Coplanar waveguide (CPW): strip and ground on the same
  side, nothing under it, 1.6 mm FR 4, er 4.4, tan d 0.02. We assumed the lab mill can cut
  a 0.2 mm gap and a 0.25 mm strip. That has to be checked with the lab.

## Lines

| | 50 ohm | 70.7 ohm | eff er | guided wavelength | 90 / 180 deg |
|---|---|---|---|---|---|
| M4 | 0.38 mm | 0.19 mm | 3.27 | 28.6 mm | 7.14 / 14.29 mm |
| M2 | 1.48 mm | 0.74 mm | 3.51 | 27.6 mm | 6.90 / 13.80 mm |
| S | 1.19 mm strip, 0.2 mm gaps | 0.37 mm strip, 0.2 mm gaps | 2.54 | 32.4 mm | 8.10 / 16.20 mm |

The toolbox will not model copper thicker than a tenth of the height (M4) or of the gap
(S), so those two use 21 um and 18 um copper. The real 35 um copper makes the lines a few
ohms lower, so the final widths need a check in the JLCPCB calculator (M4) or an EM run (S).

## Comparison

| | M4 | M2 | S |
|---|---|---|---|
| Phase error (R3, 10 deg) | 1.0 deg | 6.0 deg | 2.6 deg |
| Loss per state | 3.12 to 3.46 dB | 4.15 to 4.52 dB | 3.54 to 3.92 dB |
| Loss spread (R5, 1 dB) | 0.34 dB | 0.37 dB | 0.38 dB |
| Worst return loss in band (R6, 10 dB) | 12.4 dB | **7.3 dB** | 10.3 dB |
| Board loss with connectors (R7, 5 dB) | 4.87 dB | **5.81 dB** | **5.14 dB** |
| Combiner over ideal / isolation (R9) | 0.81 dB / 25.7 dB | 0.69 dB / 29.1 dB | 0.61 dB / 25.2 dB |
| Filter loss, circuit model (R11) | 2.68 dB | 2.71 dB | 2.89 dB |
| 2.4 GHz rejection (R10) | 70.5 dB | 70.5 dB | 99 dB |
| Smallest feature (R19) | 0.23 mm filter gap, 0.19 mm line | 0.145 mm filter gap | 0.2 mm gaps, inner filter gaps to size |
| Range, one amplifier (R13) / closest (R14) | 16.1 m / 0.11 m | 14.0 m / 0.10 m | 15.2 m / 0.10 m |
| Board, 5 pcs with shipping and duty | about $60 (estimate) | about $25 (estimate) | $0, lab |
| Total with the $82 of parts (R22) | **$142** | **$107** | $83 |
| Misses | R22 | R6, R7, R22 | R7 by 0.14 dB |

Phase shifter: every option uses the switch pin tapers needed to get two lines out of
pins 0.35 mm apart (0.6 mm on M4, 1.28 mm on M2, 1.44 mm on S), 1.8 pF blocks with their
pads, and a search over the reference and joint lengths. M4 picks a 2 mm reference and a
4.5 mm joint, S picks 7.5 and 6.5 mm. M2 never reaches 10 dB return loss: its 1.48 mm lines
still need long tapers at the pins.

DC block: Murata GJM1555C1H1R8BB01 (GJM15, 0402, C0G, 1.8 pF). With about 0.4 nH of body
inductance it resonates near 5.9 GHz, so it is close to a short in our band. We should
confirm the self resonance on Murata's SimSurfing data before ordering.

Combiner: the resistor sits on short traces where an 0402 can really go (arm ends 0.34,
0.89 and 0.57 mm apart). All three pass R9. The model ignores coupling between the arms,
which is strongest on S where the arms share a slot.

Filter: M4 and M2 use the edge coupled design we already have, scaled to the board. On M4
the filter has to sit over L3 with L2 cut away, otherwise its gaps shrink to about 0.04 mm.
On S the filter is three shorted quarter wave CPW stubs (shorted straight to the side ground,
no vias). The end couplings are 0.1 pF 0402 parts (GJM1555C1HR10BB01). The two inner
couplings need about 0.09 pF each, which is more than a plain gap in the strip gives. They
will probably need short interdigital fingers, sized in an EM model. The S filter also has
a second passband near 8.9 GHz, only 5 dB down, inside the amplifier's band.

Range: same method as `board_candidates.m`, with the filter loss raised by the 2.25 dB the
EM model added on the 1.6 mm design. Every option clears R13 and R14.

Cost: we could not get firm JLCPCB prices because the quote page needs a login. The board
figures are our estimates for 132 x 142 mm boards. The 4 layer boards are several times the
price of 2 layer, and shipping and US import duty come on top. Either way a JLCPCB order
puts the project over the $100 limit, unless the lab lends the detector and cables.

## Recommendation

Build **S**, the single layer CPW board, in the lab. It is the only option within $100
and it meets the phase, match, combiner and filter targets. It misses R7 by 0.14 dB,
which costs about 1 m of range and still leaves 15 m. M4 is the best performer and the
fallback if the lab cannot hold 0.2 mm gaps, but it costs about $60 more and breaks R22.
M2 has no advantage: it fails the match and the loss targets and still costs money.

## Still open

- Ask the lab what gap and strip width their mill holds. Everything in S assumes 0.2 mm.
- CPW grounds on both sides of each line must be tied together at every junction, switch
  and resistor. On one layer that means 0402 zero ohm jumpers or wire bridges. Their
  number and placement are not in the model.
- EM checks on S: the 35 um copper, the switch pin fan with a ground finger between the
  two lines, and the inner filter couplings.
- The S filter second passband at 8.9 GHz. A short low pass section or a different
  resonator could clean it up.
- Firm JLCPCB prices if we keep M4 as the fallback.
