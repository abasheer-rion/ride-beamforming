# Amplifier Circuit vs Beamforming Network

> **Decision (Sept 17, 2026): the team picked the Beamforming Network.** This comparison is kept for reference. Current plan: `05 Proposal Review and Build Plan.md`.

Sub-6 GHz RF Beamforming track, RIDE Fall 2026. Written Sept 17, 2026 from the course document, the kickoff slides, and the instructor's update that splits the RF hardware work into two separate projects.

## The short answer

Default pick: **Beamforming Network**.

Switch to **Amplifier Circuit** if the instructor confirms the amplifier group will design and fabricate its own amplifier board. If that's true, the amplifier is the deeper EE project and the better match for RF front-end and analog roles.

Why the default leans beamforming: the written materials leave the amplifier's scope open, and most of the signals point toward a lighter version.

- Course document, section 3.1: "students may investigate either an existing amplifier module or a simulated amplifier architecture."
- Slide 3: "RF circuit simulation will also be used to study amplifier gain, matching networks, S-parameters, and stability."
- Slide 9 uses a generic off-the-shelf amplifier board (printed label reads about 5 to 6000 MHz, 20 dB gain) as the example amplifier.

The beamformer, on the other hand, is a design, simulate, fabricate, and measure project in every document. Week 2 is dedicated to "RF Splitter, Meandering Lines, and AWR," Week 10 is fabrication, and the slides give specific phase targets.

The one question that settles it (ask at Friday's meeting or on Teams):

> Will the amplifier group design and fabricate its own amplifier board (a transistor or gain-block IC with our own bias, matching, and layout), or characterize an existing module and simulate?

## Where each project sits in the system

```
Signal        RF amplifier      Power       Phase-delay paths            Antenna
generator ->  (~15 dB gain) ->  divider ->  22.5 / 45 / 90 / 180 deg ->  elements ->  steered beam
              [AMPLIFIER]       [------- BEAMFORMING NETWORK -------]    [ANTENNA]
                                                 ^
                                                 | phase-state select (RF switches, STM32)
                                                 [PHASE CONTROL, ECS 1192]
```

The amplifier has one neighbor on each side: the source and the beamformer. The beamformer touches almost everything: the amp output on its input, the antennas on its outputs, and the phase-control group's switches in the middle (if switches are used). That makes the beamforming person the natural owner of integration.

A system point worth knowing for either role: this project uses one amplifier ahead of a passive beamformer. Most modern phased arrays (radar, 5G, satcom) put an amplifier on each element after the phase shifter instead, so the phase shifter's loss happens before the gain and each element's output power adds up in the air. Being able to explain that tradeoff in an interview shows you understand the whole chain, not only your block.

## What you would actually design and build

### Amplifier Circuit

What you build depends on which version the instructor picks, and the versions differ a lot in depth.

| Version | What you do | Design depth |
|---|---|---|
| A. Characterize an existing module | Power it up, measure S11, S21, S22, gain vs frequency, P1dB, and harmonics; check stability from measured S-parameters | Low design, decent lab practice |
| B. Gain-block IC on your own board | Pick an internally matched 50 ohm gain-block IC; design the bias feed (RF choke or resistor), DC-blocking and decoupling caps, and a grounded coplanar layout with via fencing; add a stabilizing network if needed | Medium |
| C. Discrete transistor stage | Pick a SiGe BJT or GaAs pHEMT, choose the bias point, design stability, input and output matching, and bias tees, lay it out, then fabricate and measure | High. This is the standard RF amplifier design flow (Pozar, Microwave Engineering, ch. 12) |

On version B: even "easy" gain blocks can oscillate. Mini-Circuits publishes a stabilizing-network app note for its PGA-103+ gain block (AN60-064). That's useful evidence if you want to argue for more design scope.

Version C, step by step:

1. Agree on the operating frequency with the group, then pick a transistor that has vendor S-parameter files at a few bias points. Infineon's BFP740 SiGe transistor is one example with published WLAN (2.4 and 5 GHz) application notes. Check stock before committing.
2. Design the DC bias network (resistor or active bias) and confirm the operating point in simulation.
3. Check stability across a wide band, not only at the operating frequency: Rollett K with |Delta|, or the single mu factor, from tens of MHz up to several GHz. Low-frequency instability is a common surprise because transistor gain is highest there.
4. Add stabilization (series or shunt resistor, sometimes an RC in the bias path) until the device is unconditionally stable.
5. Design input and output matching networks on the Smith chart for about 15 dB gain with S11 and S22 better than roughly -10 dB.
6. Design the bias tees: RF chokes or quarter-wave lines, and bypass caps chosen by self-resonant frequency, not only by value.
7. Lay out the board, then EM-simulate the layout. Ground vias and pad parasitics shift the match at GHz frequencies.
8. Fabricate and assemble (small parts: SOT-343 transistor, 0402 passives). Bring it up on a current-limited supply and check bias before applying RF.
9. Measure S-parameters, P1dB (sweep input power with the signal generator and read output on a power meter or spectrum analyzer), and harmonics. Look for oscillation on the spectrum analyzer with the input terminated. Watch gain as the board warms up.
10. Connect to the beamformer and confirm the amp stays stable driving the beamformer's input impedance in every phase state.

### Beamforming Network

This is a passive microwave circuit. Concretely:

1. **50 ohm microstrip lines** on the chosen board. Rough widths: about 3.06 mm on 1.6 mm FR-4, about 1.82 mm on 0.813 mm Rogers RO4003C (closed-form estimate; confirm in AWR TXLine or ADS LineCalc).
2. **Power divider**, most likely a Wilkinson: two quarter-wave sections of 70.7 ohm plus a 100 ohm isolation resistor. Cascade two stages for a 1-to-4 split if the array has four elements.
3. **Delay lines** for 22.5, 45, 90, and 180 degrees. The extra length for a phase step is dL = (dphi / 360) x lambda_g. At 3.5 GHz on FR-4 that's about 2.9, 5.9, 11.7, and 23.5 mm. Longer lines get meandered to fit, and neighboring meander segments couple to each other, which shifts the phase. That coupling is why the EM simulation matters.
4. **Phase-state architecture.** There are two possibilities, and the documents don't say which:
   - Fixed delay lines, one board per beam direction. Simpler and less interesting.
   - A switched-line phase shifter, where SPDT RF switches pick the reference or delay path for each bit. The four values are binary-weighted, which is exactly how a 4-bit phase shifter is built: 16 states from 0 to 337.5 degrees in 22.5 degree steps. The RF switch slide (slide 16, ECS 1192) supports this reading. Confirm with the TA.
5. **Simulate** in AWR or ADS: schematic first (with bend, tee, and step-discontinuity models), tune lengths to hit the phase targets, then EM-simulate the full layout.
6. **Tolerance study:** how much phase error comes from etching error or FR-4 permittivity variation. Example: a 180 degree line at 2.4 GHz on FR-4 lands anywhere from about 176 to 184 degrees as the dielectric constant ranges from 4.2 to 4.6. At 5.8 GHz, a 0.1 mm length error alone is about 1.3 degrees.
7. **Fabricate** and add SMA connectors.
8. **Measure** each path with the VNA (unused ports terminated in 50 ohm): |S21| for amplitude balance, angle of S21 for relative phase, S11 for input match, and isolation between outputs.
9. **Integrate** with the antenna group and verify the beam moves in the anechoic chamber.

A note on the four phase values. With half-wavelength element spacing, a progressive phase of 22.5, 45, or 90 degrees between neighboring elements steers the beam about 7.2, 14.5, or 30 degrees off broadside. A 180 degree progressive phase points the beam along the array axis (endfire) and creates a grating lobe, which a patch array can't use. That's more evidence the four values are phase-shifter bit sizes rather than four steering states.

## Head-to-head

The amplifier column assumes version B or C.

| | Amplifier Circuit | Beamforming Network |
|---|---|---|
| Circuit type | Active and nonlinear, needs DC bias | Passive and linear, no supply unless switches are used |
| Core theory | Transistor S-parameters, stability (K, mu, stability circles), available gain, gain circles, Smith chart matching, compression and intermodulation, efficiency | Transmission lines, characteristic impedance, effective permittivity, guided wavelength, electrical vs physical length, multiport S-parameters, divider design, array factor and steering |
| What makes it hard | Oscillation, bias and thermal behavior, layout parasitics, ground inductance, component self-resonance | Holding relative phase to a few degrees across paths, amplitude balance, meander coupling, fabrication tolerance, phase that changes with frequency |
| Typical first-board problem | Oscillates or the bias point is off; may need rework or a second board | Phase off by a few degrees; usually fixable by adjusting lengths or calibrating it out |
| Circuit simulation | S-parameter, DC, stability factors; harmonic balance for P1dB if a nonlinear model exists | Line calculators, schematic tuning and optimization for phase targets |
| EM simulation | Layout check around the transistor and bias network | Central to the work: full layout with meanders and junctions |
| Lab work | Bench-supply bring-up, VNA with attenuation, spectrum analyzer for oscillation and harmonics, power meter for P1dB | Multiport VNA measurements, calibration and reference-plane de-embedding, chamber patterns with the antenna group |
| Assembly | Fine-pitch soldering, a dozen or more components | Mostly copper geometry, SMA connectors, one resistor per Wilkinson, plus switch ICs if used |
| Final demo | Gain and compression plots | A beam that visibly moves in the chamber (the final presentation is 40% of the grade) |
| Main risk | Scope shrinks to "measure a module," or oscillation eats the schedule | Scope stays at "a few lines of different length" unless you push for switches or a 1-to-4 network |

## Technical difficulty

The two projects are hard in different ways.

The amplifier is hard to debug. Things that aren't on the schematic, like via inductance, a capacitor used past its self-resonant frequency, or a ground return that couples back to the input, can turn an amplifier into an oscillator. Stability has to hold at every frequency where the transistor has gain, not only in the band you care about. When the board works, the result is a short list of numbers (gain, match, P1dB). When it doesn't, finding out why is where most of the learning happens.

The beamformer is hard to get precise. Every millimeter of line is phase, and what gets measured is the relative phase between paths, so small errors in each path add up. Nearly everything can be simulated ahead of time, so the challenge is careful modeling, tolerance analysis, and clean measurement, more than chasing a failure you can't see.

If the amplifier is version C, it's the harder project. If it's version A, the beamformer is clearly harder.

## EE knowledge you'd gain

**Amplifier**

- How a transistor behaves as a two-port at GHz frequencies, and why its S-parameters depend on bias
- Stability analysis and stabilization, which carries over to op-amp and feedback design
- Impedance matching with lumped and distributed elements on the Smith chart
- Nonlinear behavior: P1dB, harmonics, IP3, and how they relate to bias and supply
- Bias networks, RF chokes, decoupling, and component self-resonance
- RF layout and grounding at GHz frequencies
- Output power and efficiency (PAE)

**Beamforming**

- Transmission-line theory in practice: Z0, effective permittivity, guided wavelength, discontinuities, dispersion
- Multiport network analysis and power division, including why the Wilkinson needs its resistor
- Phase shifter design and the metrics industry uses for it (RMS phase error, RMS amplitude error)
- True time delay vs phase shift, and what beam squint is
- Array theory: array factor, steering, element spacing, grating lobes
- EM simulation workflow and simulation-vs-measurement correlation
- VNA calibration and de-embedding for phase-accurate measurements

Both teach Smith chart matching and S-parameters. The beamformer builds the transmission-line foundation that amplifier design assumes you already have.

## Simulation and software

| | Amplifier | Beamforming |
|---|---|---|
| Circuit sim (ADS or AWR Microwave Office) | Vendor S-parameter or nonlinear model, DC bias, stability factor vs frequency, matching optimization, harmonic balance | TXLine or LineCalc for dimensions, schematic with discontinuity models, optimization to hit phase targets |
| EM sim | Layout verification (AXIEM or Momentum) | Full layout (AXIEM or Momentum), or HFSS/CST for the board with connectors |
| Data work (MATLAB or Python) | Compute K and mu from measured S-parameters, plot compression curves | Compute relative phase and amplitude from measured data, feed measured phases into an array-factor model, compare the predicted beam with chamber data |

Python tip for either project: the scikit-rf library reads VNA Touchstone files (.s2p) and handles S-parameter math, calibration, and plotting. Using it well is a small resume point on its own.

## Fabrication and lab work

Both projects put a PCB into fabrication around Week 10 and measure it. The amplifier has more assembly and bring-up (power supply, bias check, hunting oscillations). The beamformer has more measurement (every path and every state, then the chamber with the antenna group). If you want the most time on lab instruments, pick the beamformer. If you want the most time with a soldering iron and a misbehaving board, pick the amplifier.

## Resume and interview value

Example resume bullets (fill in your measured numbers):

- **Amplifier:** "Designed and built a single-stage X GHz transistor amplifier with Y dB gain; achieved unconditional stability (K > 1) from 0.1 to 10 GHz using resistive stabilization; measured P1dB of +Z dBm and input return loss better than W dB."
- **Beamforming:** "Designed a 1-to-4 Wilkinson feed and 4-bit switched-line phase shifter (22.5 degree step) at X GHz; measured RMS phase error of Y degrees across 16 states; demonstrated beam steering to +/-30 degrees in an anechoic chamber."

Interview questions each project prepares you for:

| Amplifier | Beamforming |
|---|---|
| How do you know an amplifier is stable? What are K and mu? | How does a phased array steer its beam? |
| Why can an amplifier oscillate outside its band? | What sets element spacing, and what is a grating lobe? |
| What are P1dB and IP3, and why do they matter? | Why does a Wilkinson divider have a resistor? |
| How would you bias an LNA differently from a PA? | What's the difference between a phase shifter and true time delay? |
| Why do RF chokes and bypass caps only work over a certain frequency range? | Why doesn't a meandered line give the phase you calculated? |
| Conjugate match vs noise match vs power match | How do you calibrate a VNA and move the reference plane? |

RF interviewers will ask S-parameter and Smith chart questions either way. What moves the needle on a resume is having designed something yourself and compared the measurement to your simulation. Version A of the amplifier doesn't give you that. The beamformer does.

## Career relevance

- **Amplifier:** RF front-end, PA, and LNA design; RF applications and product engineering at semiconductor companies such as Qorvo, Skyworks, Qualcomm, Analog Devices, and Texas Instruments. It's also a good base for later analog or RF IC design, which usually expects a graduate degree.
- **Beamforming:** phased-array and antenna engineering, radar, satellite communication, cellular base stations, and RF systems or integration roles. Defense and aerospace companies (RTX, Lockheed Martin, L3Harris, Northrop Grumman) and satcom companies (for example SpaceX Starlink) hire for this work.
- **Both:** RF test and validation roles value real VNA and spectrum analyzer time, including calibration.

## Schedule fit

Course calendar: Week 2 splitters, meanders, and AWR; Week 3 embedded and phase control; Week 4 antennas and EM; Week 5 optional CSI; Weeks 6 to 9 update meetings; Week 10 fabrication and first tests; Weeks 11 to 14 integration and testing; Week 15 final presentation (Dec 7).

A Week 10 fabrication target means Gerber files go out around Week 8 or 9 to allow for PCB lead time. That leaves room for one quick second board at most, which hurts the amplifier more, since first amplifier boards often need rework.

| Week | Amplifier (version C) | Beamforming |
|---|---|---|
| 1 to 2 | Agree on frequency; pick transistor; get S-parameter files | Agree on frequency, substrate, element count; 50 ohm line and Wilkinson in AWR |
| 3 to 4 | Bias design; wideband stability analysis and stabilization | Decide fixed vs switched lines with the phase-control group; design delay lines |
| 5 to 6 | Matching networks; gain, match, and stability over the band | Meanders, EM simulation, phase tuning, tolerance study |
| 7 to 8 | Layout, EM check, order parts | Full layout with connectors and switches, final EM run |
| 9 | Gerbers out | Gerbers out |
| 10 | Assemble, bias check, first S-parameters | Measure every path and state on the VNA |
| 11 to 12 | P1dB, harmonics, oscillation check, fixes | Phase calibration, simulation vs measurement |
| 13 to 14 | Cascade with the beamformer, check stability into its load | Integrate with antennas, chamber pattern measurements |
| 15 | Final presentation | Final presentation |

## Making either one more substantial

**Amplifier**

- If the group uses a module, propose designing a discrete stage alongside it and comparing the two.
- Compute K and mu from your own measured S-parameters over the full VNA range, not only the band of interest.
- Measure P1dB and, if two signal generators and a combiner are available, OIP3 with a two-tone test.
- Measure gain drift as the board warms up.

**Beamforming**

- Push for the switched 4-bit version instead of fixed lines, and report RMS phase and amplitude error over all 16 states.
- Feed your measured phases into a MATLAB or Python array-factor model, predict the pattern, and compare with the chamber result.
- Try an unequal-split divider that tapers amplitude across the array to lower the sidelobes.
- Stretch goal: a 4x4 Butler matrix (branch-line hybrids, crossovers, fixed phase shifters) that forms four beams with no switches at all.

## Decision checklist

- Instructor says the amp group designs its own board (version B or C): pick **Amplifier**, if you're willing to own the bring-up risk.
- Instructor says module characterization or simulation only: pick **Beamforming**.
- Beamformer turns out to be fixed lines only: still pick **Beamforming**, and propose the switched version or the array-factor comparison as your individual contribution (the final report is graded individually).
- Check whether your ECS section number (1192, 2192, 3192, 4192) limits which project you can join. The course document says students work on portions of the system "according to their course level."

## Sources

- Course document: `01 Course Materials/Sub-6 GHz RF Beamforming - Course Document.pdf` (sections 2, 3.1 to 3.7, 4, 5)
- Kickoff slides: `01 Course Materials/RIDE Fall 2026 - Kickoff Slides.pptx` (slides 3, 7, 8, 9, 13, 14, 16, 17)
- Mini-Circuits AN60-064, PGA-103+ stabilizing network: https://www.minicircuits.com/appdoc/AN60-064.html
- Infineon BFP740 product page: https://www.infineon.com/part/BFP740
- Line widths, lengths, and steering angles: `06 Notes and References/RF Quick Reference.md`
