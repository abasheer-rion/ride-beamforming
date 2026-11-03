# Board requirements

Nov 3, 2026

What the receive board has to do, with the number we are designing to and where
that number came from. Every candidate board gets checked against this list
before we pick one to print.

Status: **set** means our simulations or the course fix it. **assumed** means we
picked it and nothing has checked it yet. **open** means we still have to decide
or measure it.

## Signal path

| ID | Requirement | Target | Why, and where it comes from | Status |
|---|---|---|---|---|
| R1 | Centre frequency | 5.8 GHz | Class wide band. Half wavelength spacing 25.844 mm. `report.tex` design table | set |
| R2 | Phase states per antenna | 4 (0, 90, 180, 270 deg) | 2 bits cost 0.77 dB mean and 1.44 dB worst toward the target, under the 3 dB limit. 3 bits would cut the worst gap between beams from 1.52 to 0.17 dB, but need 8 more switches. `find-then-steer.csv`, `ura-gain-vs-bits.csv` | set |
| R3 | Phase error per state, as built | 10 deg or less | Sim gives 3.3 to 3.5 deg. A 0.1 mm line error or FR 4 at 4.2 instead of 4.4 adds up to about 5 deg on the 90 deg state and more on 270. `phase-shifter-states.csv`, `phase-shifter-tolerance.csv` | set |
| R4 | Every state measured and stored | all 16 (4 antennas x 4 states) | The power only rebuild uses the actual state values. Errors we measure cost nothing; errors we guess do. `ura_find_then_steer.m` | set |
| R5 | Loss spread between states | 1 dB or less | Sim spread is 0.81 dB (2.69 to 3.50 dB). Larger spread makes some settings much weaker than others in the 64 setting sweep. `phase-shifter-states.csv` | assumed |
| R6 | Return loss at every state | 10 dB or better | Back to back stages gave about 8 dB on states 1 and 3. A 3 mm reference path and a 5 mm joint between the stages gives 12.6 dB worst case with no added loss. `phase-shifter-states-matched.csv`, `phase_shifter_matching.m` | set |
| R7 | Loss from antenna port to combiner output | 5 dB or less | Shifter 3.52 dB worst state, combiner 0.46 dB, connectors and cable 0.6 dB (assumed): 4.58 dB. `board-candidates.csv` | set |
| R8 | Channel to channel spread before calibration | 10 deg, 0.5 dB | With broadside calibration MUSIC stays at about 0.15 deg up to this spread. Without it the error grows to 5 deg. `ura-channel-errors-doa.csv` | set |
| R9 | Combiner | 4 into 1, under 1 dB over the ideal split, 20 dB isolation | Three 2 way Wilkinsons: 0.46 dB over the ideal 6.02 dB, 21 dB isolation or better, all ports under -20 dB, for FR 4 from 4.2 to 4.7. 70.7 ohm arms 1.67 mm wide, 6.74 mm long. Circuit model only. `wilkinson-combiner.csv` | set |
| R10 | Bandpass filter before the detector | 3 resonators, 10 percent bandwidth | Over 50 dB rejection of 2.4 GHz WiFi with every design. 10 percent holds within 0.4 dB over FR 4 at 4.2 to 4.7. 5 percent can lose 8.4 dB. `bandpass-filter-designs.csv`, `bandpass-filter-tolerance.csv` | set |
| R11 | Filter loss | 3 dB or less | Circuit model 2.7 dB, but the EM model gives 4.9 dB. We need to close that gap or accept the extra loss. `bandpass-filter-em.csv` | open |

## Detector and range

| ID | Requirement | Target | Why, and where it comes from | Status |
|---|---|---|---|---|
| R12 | Power at the detector | between about -60 and 0 dBm | AD8318 usable range, to check on our module at 5.8 GHz. `bandpass_filter.m` (`det_floor`) | assumed |
| R13 | Range to a 0 dBm beacon, 10 dB margin | 10 m or more | One PMA3-83LN+ after the combiner gives 17 m with 6 dBi patches, 11 m with 2 dBi. No amplifier gives 2.3 m. `board-candidates.csv` | set |
| R14 | Strong signal at short range | no saturation at 1 m | One amplifier stays in range down to 0.12 m. Two amplifiers saturate the detector inside 1.1 m, which rules them out for bench tests. `board-candidates.csv` | set |

## Control and timing

| ID | Requirement | Target | Why, and where it comes from | Status |
|---|---|---|---|---|
| R15 | Control lines | 16 at 3.3 V logic | 4 antennas x 2 bits x 2 lines. The Nucleo drives 3.3 V. SKY13587 control levels to check | assumed |
| R16 | Time per setting | 0.68 ms or less | A drone at 20 m/s and 100 m moves 11.5 deg/s. Holding 0.5 deg over a 64 setting sweep needs the sweep under 44 ms. `report.tex` limitations | set |
| R17 | Settling after a switch change | well under R16 | Firmware waits 20 us now. Measure on the bench. `firmware/bf/bf_config.h` | open |

## Physical and cost

| ID | Requirement | Target | Why, and where it comes from | Status |
|---|---|---|---|---|
| R18 | Board material | FR 4, 1.6 mm, er 4.4 | Cheapest. All line lengths assume it. 50 ohm width 3.257 mm. `phase-shifter-lines.csv` | set |
| R19 | Smallest feature | 0.29 mm gap | The filter end gaps. Has to suit whoever makes the board (lab mill or JLCPCB) | open |
| R20 | RF connectors | 4 SMA in, 1 SMA or header out to the detector | Antennas come from the antenna group on RG316 cable | set |
| R21 | Antenna spacing | 25.844 mm, held by the antenna mount | Spacing sets grating lobes. The board only needs equal cable lengths, and calibration removes what is left. `ura-spacing-tolerance.csv` | set |
| R22 | Total cost | $100 or less with tax and shipping | Course limit. $64.38 typical case plus $15.71 for the PMA3-83LN+ (Mini-Circuits, qty 1) and about $2 of bias parts: about $82. `2x2-budget.xlsx` | set |

## Conflicts we found, and how we settled them

- **C1. Amplifiers.** The 36 m in the report assumed two PMA3-83LN+ that were
  not in the design. Settled: **one** amplifier after the combiner. It gives
  17 m, works at the bench without saturating, and adds about $18.
  Two amplifiers reach 31 m but saturate inside 1.1 m.
- **C2. Antenna gain.** The range math now uses the 6 dBi patch for receive and a
  2 dBi dipole for the beacon. With 2 dBi patches instead, one amplifier still
  gives 11 m, so R13 holds either way.
- **C3. Board loss.** Now built up from parts: 4.58 dB, not 4 dB.
- **C4. Return loss.** Fixed by the trace lengths around the switches (R6).

## Candidate boards

| Board | Range | Closest usable | Cost |
|---|---|---|---|
| A: no amplifier, 10% filter | 2.3 m | 0.1 m | $64 |
| **B: one amplifier, 10% filter** | **17 m** | **0.12 m** | **$82** |
| C: one amplifier, 15% filter | 17 m | 0.13 m | $82 |
| D: two amplifiers, 10% filter | 31 m | 1.1 m | $100 |

B and C are within 0.3 m of each other because the detector floor, not the
filter, sets the range with one amplifier. B keeps the filter we already
checked in the EM model and rejects more 5 GHz WiFi, so **B is our pick**.
Numbers from `matlab/board_candidates.m`, plot in `results/board_candidates.png`.

## Still open

- R11: the printed filter loses 4.9 dB in the EM model against 2.7 dB in the circuit model. B already uses 4.9 dB.
- R12, R15, R17: detector range, switch control levels and settle time, all to measure or check in data sheets.
- R19: who makes the board, which decides whether the 0.29 mm filter gaps are possible.
- EM checks of the matched phase shifter and the combiner.

Schematic for board B: `hardware/kicad/` (PDF in `hardware/kicad/build/receive-board.pdf`).
