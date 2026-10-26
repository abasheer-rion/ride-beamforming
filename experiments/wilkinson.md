# 2-way Wilkinson on 1.6 mm FR4

Three 2-way Wilkinsons in a tree make the 4-way combiner behind the phase
shifters. Script: `matlab/wilkinson_2way.m`. Numbers in `wilkinson-lines.csv`,
`wilkinson-sparams.csv`, `wilkinson-tolerance.csv`, `wilkinson-em.csv`.

Board: FR4, εr 4.4, tan δ 0.02, 1.6 mm, 1 oz copper (same as the phase
shifter and bandpass filter sims).

## Dimensions

```
 50 ohm line (ports)         3.26 mm wide
 70.7 ohm arm                1.67 mm wide   (effective er 3.28)
 quarter-wave arm            7.13 mm long   (design value, see EM below)
 resistor                    100 ohm, 0402 across a 1.0 mm gap
```

## Circuit model (ideal parts, lossy FR4 lines)

Worst over 5.725-5.875 GHz:

```
 arms           S21 @5.8   loss above 3 dB   S11      isolation S23
 quarter-wave    -3.15 dB      0.14 dB      -41 dB       -41 dB
 3/4-wave        -3.42 dB      0.41 dB      -32 dB       -32 dB
```

Quarter-wave arms are the textbook choice and the better one: a third of
the loss and a much wider band. RF PCB Toolbox's own `design()` uses
3/4-wave arms on this board (21.8 mm), which costs about 0.3 dB per stage,
0.6 dB through the two-stage tree.

## What real parts do (quarter-wave)

```
                           S11     S23 isolation   phase(S21)-phase(S31)
 nominal                  -41 dB      -41 dB          0.0 deg
 resistor 0.3 nH          -41 dB      -30 dB          0.0
 resistor 0.6 nH          -41 dB      -25 dB          0.0
 resistor 1.0 nH          -41 dB      -21 dB          0.0
 resistor 95 ohm (5%)     -41 dB      -34 dB          0.0
 one arm 0.4 mm long      -33 dB      -33 dB         -1.8
 board er 4.2             -33 dB      -33 dB          0.0
 board er 4.7             -28 dB      -32 dB          0.0
```

- **The resistor's own inductance is what eats isolation.** An 0402 is
  roughly 0.3-0.6 nH; at 5.8 GHz that is 11-22 ohm in series with the
  100 ohm. Isolation drops from -41 to about -25 to -30 dB. Use the
  smallest resistor the fab can place (0402, or 0201), thin-film, right at
  the arm ends.
- **Unequal arms skew the phase:** about 4.5 deg per mm. Mirror one arm
  from the other in layout. 0.4 mm still only gives 1.8 deg.
- **FR4's εr spread barely matters:** everything stays better than -28 dB.

## EM (RF PCB Toolbox `wilkinsonSplitter`, rectangular shape)

At 5.8 GHz:

```
 design                 S21      S31      S11      S22     isolation S23
 toolbox (3/4 wave)    -4.02    -4.00    -18.9    -13.8      -24.9 dB
 quarter-wave          -3.87    -3.86    -17.1    -15.5      -28.1 dB
```

- The quarter-wave version wins on loss and isolation. Each output is
  about 0.86 dB below the ideal 3.01 dB in EM (0.14 dB in the circuit
  model: the T-junction, steps and the resistor gap add the rest).
- **Its isolation null sits at about 5.3 GHz, not 5.8.** The junctions and
  bends make the arms electrically longer than 7.13 mm. Shortening the arms
  about 9% (to roughly 6.5 mm) should centre it; tune in EM before layout.
- Both arms come out equal: S21 and S31 agree within 0.03 dB.
- The circular shape in the toolbox did not work here: its resistor did not
  load the arms in EM (S22 and S23 both near -6 dB, a plain T-junction).
  The script uses the rectangular shape.

## What it means for the combiner

- Each 2-way stage costs about 0.9 dB beyond the split in EM, so the 4-way
  tree costs about 1.7 dB. That is part of the "4 dB board loss" used in
  the range estimates.
- Isolation of about -25 to -28 dB at 5.8 GHz keeps one antenna path's
  switching from pulling on the others.

## Next

- Shorten the arms in EM until the isolation null lands on 5.8 GHz.
- Put one 2-way Wilkinson with three SMAs on the test board; on the VNA,
  pass if S21 and S31 are within 0.2 dB and a few degrees of each other,
  S11 < -15 dB, and S23 < -20 dB.

## Bug fixed while writing this

The first run measured the quarter-wave length from the S21 phase of a
70.7 ohm line seen from 50 ohm ports, which is not βL. That put the design
5% off frequency (isolation null at 6.1 GHz). The script now takes S21 in
the line's own impedance. The phase shifter and bandpass scripts use 50 ohm
lines, so they were not affected.
