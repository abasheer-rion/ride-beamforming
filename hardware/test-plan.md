# Board B test plan

Nov 3, 2026

Every test has an ID. The schematic, the board and `hardware/traceability.csv`
use these IDs, so any part on the board leads to the test that checks it, the
requirement it serves (`hardware/requirements.md`) and the sim or report it
came from.

Run them in order. Each one only needs what the earlier ones proved.

| ID | Test | Equipment | Pass if | Checks | Compare with |
|---|---|---|---|---|---|
| T1 | Thru line coupon, J921 to J922 | VNA | Loss and phase we can subtract from T2 to T4 | R18, R20 | 50 ohm line, `phase-shifter-lines.csv` |
| T2 | Filter coupon, J911 to J912 | VNA | Loss at 5.8 GHz at or under 4.9 dB, 2.4 GHz down 50 dB or more | R10, R11 | `bandpass-filter-em.csv`, report section on the filter |
| T3 | Phase shifter coupon, all four states (J901 to J902, states set on J903) | VNA, bench supply | Phase within 10 deg of 0, 90, 180, 270; loss spread 1 dB or less; return loss 10 dB or better | R2, R3, R5, R6 | `phase-shifter-states-matched.csv` |
| T4 | Wilkinson coupon, J931 to J932 and J933 | VNA | Under 1 dB over the ideal 3 dB split, isolation 20 dB or better | R9 | `wilkinson-combiner.csv` |
| T5 | Power up from the Nucleo | Multimeter | D501 on, 5 V on TP501, about 60 mA drawn | R22 (amplifier fitted), supply | PMA3-83LN+ data sheet |
| T6 | Control lines: `SET` each state, measure every line | Multimeter or scope | Line A and B opposite, both switches of a stage follow | R15, R17 | `firmware/README.md` |
| T7 | Combiner on the board: C701 moved to C702, inputs J101 to J401, output J702 | VNA | Same as T4 for all four inputs, plus every shifter state through it | R7, R9 | `wilkinson-combiner.csv` |
| T8 | Amplifier: C705 moved to C706, output on J703 | VNA or signal generator and detector | Gain near 20.8 dB at 5.8 GHz | R13, R14 | `board-candidates.csv`, PMA3-83LN+ S parameters |
| T9 | Detector: signal generator into the AD8318 at known levels | Signal generator, Nucleo `READ` | Slope and intercept measured, replace the data sheet values | R12 | `firmware/bf/bf_config.h` |
| T10 | Whole board: broadside calibration, then `SWEEP` with a beacon at known angles | Beacon, Nucleo, MATLAB | Direction error and steering loss near the sims; sweep under 44 ms | R8, R13, R16 | `find-then-steer.csv`, `power-only-snr.csv`, midterm report final deliverables |
