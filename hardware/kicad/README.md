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

## Before layout

- U701 land pattern against Mini-Circuits PL-456 (a 3x3 QFN-12 stands in now).
- The switch footprint from KiCad has no ground paddle pad. Add it.
- Draw `ride:BPF_3res_10pct` (the filter copper). The line footprints in `ride.pretty` are made from the sheet.
