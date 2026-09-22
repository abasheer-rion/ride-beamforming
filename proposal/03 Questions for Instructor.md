# Questions for the Instructor or TA

Updated Sept 17, 2026: Beamforming Network picked, RF Signal Direction Finder proposal agreed, $100 budget per group. Ordered by how much each answer changes the plan.

## Ask first

1. **Budget scope.** Does PCB fabrication come out of our $100, or does the lab pay for it or have a PCB mill we can use? (About $45 of our estimate is fabrication.)
2. **Architecture.** We plan to use a 4x4 Butler matrix (hybrids, crossovers, fixed 45 degree lines) instead of switched 22.5/45/90/180 degree states, because it needs no switches in the RF path and fits the budget. Is that acceptable?
3. **Receive-side framing.** Our system finds a signal's direction and steers toward it. The network is passive, so it also steers a transmitted beam. Is receive-side direction finding acceptable for this project?

## Equipment to borrow

4. **SDRs.** Does the lab have SDRs we can borrow (USRP, ADALM-Pluto, bladeRF, KrakenSDR), and how many phase-coherent receive channels?
5. **Small items.** Can we borrow SMA cables, 50 ohm terminations (at least 4), attenuators, a bench supply, and an STM32 or Arduino board?
6. **Measurement.** Which VNA (benchtop or NanoVNA) and calibration kit, and how do we book the anechoic chamber and positioner?
7. **Software.** How do we get AWR or ADS? Does the UTD MATLAB license include Phased Array System Toolbox?

## Coordination

8. **Antennas.** Should we print our own four patches, or use the antenna group's elements? We're planning 2.45 GHz with 61 mm spacing.
9. **Test signals.** Any rules for transmitting a low-power 2.4 GHz test carrier outside the chamber?

## Reports

10. **Understanding Summary (due Sept 18).** Expected length and format? One per group or one per person?
11. **Weekly reports.** Required format, and where do we submit?

## Resolved

- Amplifier vs Beamforming: team picked Beamforming (Sept 17).
- Frequency and architecture: the team chooses (instructor said the documents are a guide). Our pick: 2.45 GHz and a Butler matrix.
