# Receive board (board B) in KiCad

`receive-board.kicad_sch` is made by a script, so every line width and length
matches our sims. Open `receive-board.kicad_pro` in KiCad 10, or just look at
`build/receive-board.pdf`.

## Remaking it

```
python3 hardware/kicad/gen_schematic.py
cd hardware/kicad
kicad-cli sch erc receive-board.kicad_sch -o build/erc.rpt
kicad-cli sch export netlist receive-board.kicad_sch -o build/receive-board.net
python3 check_netlist.py build/receive-board.net
kicad-cli sch export pdf receive-board.kicad_sch -o build/receive-board.pdf
```

`check_netlist.py` checks the wiring we care about: every switch pair on the same
control lines, a DC block in every line between switches, resistors on the
Wilkinson arm ends, header pins 1 to 16 in firmware order. It should print
"0 problems".

## What is where

| Section | Refs | Notes |
|---|---|---|
| Channels 1 to 4 | J101, C101..., U101..U104, TL101..TL106 (channel 2 is 2xx, and so on) | Same layout in every row |
| Power | 5xx | +5 V only feeds the amplifier |
| Control header | J601, J602 | Pin to Nucleo pin table on the sheet |
| Amplifier and filter | 7xx | Test SMAs J702, J703 by moving one capacitor |
| Combiner | 8xx | Three Wilkinsons |
| Coupons | 9xx | Phase shifter, filter, thru line, one Wilkinson, each with its own SMAs |

## Testing once it is printed

1. Coupons first, on the VNA: thru line (J921/J922), then the filter, the
   Wilkinson, and all four states of the phase shifter coupon.
2. Power up from the Nucleo: D501 lights, +5 V on TP501.
3. Combiner alone: move C701 to C702, measure on J702.
4. Amplifier alone: move C705 to C706, measure on J703.
5. Normal build, then run `SWEEP` from the firmware.

## The board layout

`receive-board.kicad_pcb` is made by `gen_pcb.py` from the netlist, the same way the
schematic is made. It also writes the footprints it needs into `ride.pretty`
(`gen_footprints.py`). Never edit the board by hand; change the scripts and run again.

```
K=/Applications/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3
cd hardware/kicad
python3 gen_schematic.py
kicad-cli sch export netlist receive-board.kicad_sch -o build/receive-board.net
$K gen_pcb.py
$K check_pcb.py build/receive-board.net
kicad-cli pcb drc receive-board.kicad_pcb -o build/drc.rpt
kicad-cli pcb render receive-board.kicad_pcb --side top -o build/pcb-top.png
kicad-cli pcb render receive-board.kicad_pcb --side bottom -o build/pcb-bottom.png
kicad-cli pcb export svg receive-board.kicad_pcb --layers F.Cu,F.SilkS,Edge.Cuts --mode-single --fit-page-to-board -o build/pcb-top-layers.svg
```

`check_pcb.py` should print "0 problems": every net from the netlist is on the board and
every pad has the net the schematic gives it. DRC should show no errors.

What the layout does:

- Main board 132 x 102 mm, with a 40 mm coupon tab on top that breaks off along a
  V cut (drawn on User.1). The coupons are split from each other by slots with mouse bites.
  The coupon SMAs on the inner slots are fitted after the tab is broken off.
- Four identical channel rows, antennas on the left edge. Every TLINE footprint is the
  copper line itself, laid from the edge of one pad to the edge of the next.
- The 9.90 and 16.80 mm delay lines are bent into an arch so both lines of a stage end at
  the same switch. Their centre line length is still the table length.
- The second switch of each stage is turned round (see `parts.py`), so the two lines of a
  stage never cross.
- Narrow fans join the 1x1 mm switch pins to the lines. They are equal on both lines of a
  stage, so the cap and the fans add no phase difference.
- Ground vias on both sides of every RF line about every 2.5 mm, ground on both layers.
- Silkscreen: every reference, a title with test and requirement tags on every section,
  every SMA named with its test, NORMAL and TEST on the moveable caps. The fab note is on
  User.Comments.

Not done yet: the 16 control lines, +5 V and the detector line to J601 are left as
ratsnest. Everything on the RF path is copper and connected.

## What the as laid out sims say (Nov 3)

`matlab/phase_shifter_as_laid_out.m` and `matlab/wilkinson_as_laid_out.m` model the board
as drawn. Results are in `experiments/phase-shifter-as-laid-out.csv` and
`experiments/wilkinson-as-laid-out.csv`.

- Phase shifter as drawn (0.2 mm fans 3.8 and 4.6 mm long) fails badly: 53 deg error,
  12 to 24 dB loss, S11 -0.8 dB. Tapering the same fans does not fix it (best -2.5 dB).
- Two causes. The long narrow fans, and the 100 pF DC blocks: at 5.8 GHz an 0402 100 pF
  part is a 14.6 ohm inductor. A 1.8 pF part resonates near 5.8 GHz.
- Short 0.6 mm tapers at every pin with 1.8 pF blocks, re-tuned to a 3 mm reference and a
  4 mm joint, meets R3 R5 R6: 0.4 deg error, 3.06 to 3.47 dB loss, 0.41 dB spread, S11 -10.9 dB.
  But two 3.26 mm lines cannot both end within 0.6 mm of switch pins 0.35 mm apart. That
  needs narrower 50 ohm lines: a thinner board or grounded coplanar lines. This is a
  stackup decision and is not on the board yet.
- Combiner as drawn: 0.96 dB over the ideal split, 13.8 dB isolation (fails R9's 20 dB).
  Bending the arms so their ends sit 2.6 mm apart, resistor on 0.3 mm traces, keeps the
  20.96 mm links and gives 0.69 dB and 22.7 dB. Not on the board yet.

## Still open

- Re-run the phase shifter sim with the switch fans (about 3.8 and 4.6 mm of 0.2 mm trace
  at each end of each line) and the combiner sim with the link extensions (11 mm of 50 ohm
  line after TL805 and TL806). Rows 21.5 mm apart cannot be gathered with 12 + 10 mm.
- Wilkinson arm ends are 5 mm apart, the resistor sits on two short traces.
- U701 land pattern comes from the Mini-Circuits DQ1225 case drawing. We could not get PL-456
  itself; the pad length (0.60 mm) is our choice.
- The switch paddle: KiCad's SKY13351 footprint already has the data sheet ground strip in
  pad 2 (SKY13587 data sheet Fig. 12). Our copy is `ride:SKY13587_378LF`.
- Filter gap 0.29 mm against the board maker.
