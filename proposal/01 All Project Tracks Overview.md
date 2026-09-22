# All RIDE Fall 2026 Project Tracks

Everything being offered or discussed this semester, pulled from the four documents in `01 Course Materials`. Written Sept 17, 2026.

## 1. Sub-6 GHz RF Beamforming and Wireless Sensing for UAV Communication (main track)

The main course project. The team designs, simulates, fabricates, and measures a Sub-6 GHz transmitter that steers its beam electronically.

```
RF source -> RF amplifier (~15 dB) -> power divider -> phase-delay paths -> antenna elements -> steered beam
                                                        (22.5 / 45 / 90 / 180 deg)
```

Scope notes from the slides:

- No physical UAV integration this semester (slide 3). The drone is the motivation, not a deliverable.
- The project ends with VNA and anechoic-chamber measurements comparing simulated and measured RF and radiation performance.
- The operating frequency is not fixed in any document. It says only "the selected Sub-6 GHz frequency range."

### Subprojects

The instructor has since split the RF hardware work into two separate choices: **Amplifier Circuit** and **Beamforming Network**. The written documents still list them together, so section numbers below come from the documents and may change.

| Subproject | Section (per documents) | What you do | Main tools | Main output |
|---|---|---|---|---|
| Amplifier Circuit | ECS 2192/3192 in the course document figure; slide 13 tags it ECS 4/3192 | About 15 dB gain; input/output matching, bias network, stability, efficiency, linearity, thermal behavior, grounding and decoupling, avoiding oscillation, integration with the beamformer. May be an existing module or a simulated design (section 3.1) | ADS or AWR, VNA, spectrum analyzer, power meter | Amplifier board or simulation, measured S-parameters and gain |
| Beamforming Network | ECS 2192 | Power dividers, 50 ohm lines, meandered delay lines, transmission-line phase shifters for 22.5, 45, 90, 180 degrees; S11/S21, insertion and return loss; integration with antennas | AWR or ADS, EM simulation, VNA | Divider and phase-shift board with measured S-parameters |
| Phase Control and Software | ECS 1192 | Understand phase shift vs steering; select phase states electronically; control RF switches or other hardware (STM32-type MCU); check repeatability; show dynamic control of the signal path. Can be done in simulation if hardware isn't available | Embedded C on STM32, control software | Working phase-state control and demo |
| Antenna Design and Fabrication | ECS 3192 | Patch or Vivaldi antenna (slide 8 says Vivaldi); resonance, matching, bandwidth, gain, pattern, efficiency; EM simulation, fabrication, measurement; integration with the beamformer and array | HFSS or CST, VNA, anechoic chamber | Fabricated antenna with measured vs simulated results |
| RF Modeling and System Simulation | ECS 4192 | Circuit and EM simulation of lines, matching networks, phase shifters, antennas, amplifier interfaces, and the full RF path; compare circuit and EM results; help other groups verify designs | ADS, AWR, HFSS, CST | Simulation models and performance predictions |
| RF Measurements and Characterization | All students | VNA calibration; return and insertion loss; gain and phase; antenna patterns; beam-steering check; simulation vs measurement; sources of measurement error | VNA, signal generator, spectrum analyzer, RF power meter, oscilloscope, anechoic chamber | Measured data and error analysis |

Section numbers appear to track course level (the course document says students work on portions "according to their course level and assigned responsibilities"). Confirm whether yours limits your choice.

### Tools named in the documents

- EM simulation: CST, HFSS
- Circuit simulation: ADS, AWR
- Data visualization: MATLAB, Origin
- Measurement (slides): vector network analyzer, spectrum analyzer, oscilloscope, over-the-air characterization. Slide 17 also shows a NanoVNA.
- Measurement (course document adds): signal generator, RF power meter, anechoic chamber

Detailed comparison of the two RF hardware options: `02 Amplifier vs Beamforming Comparison.md`.

## 2. Smart Wi-Fi Sensing System Using Channel State Information (CSI)

Built on PicoScenes (https://ps.zpj.io/). A Wi-Fi transmitter and a PicoScenes-compatible receiver capture CSI, which is then processed to sense people in a room.

```
Wi-Fi Tx/AP -> indoor environment -> Wi-Fi Rx + PicoScenes -> CSI processing -> presence/motion -> zone localization -> live dashboard
```

**Two versions exist in the documents.**

- The course document (section 3.8) describes it as an **optional introductory activity** that doesn't change the scope of the RF project: plot CSI amplitude over time and compare conditions (empty room, standing, sitting, walking, hand or body movement). Advanced machine learning, real-time activity recognition, custom PicoScenes development, and advanced Wi-Fi driver development are listed as out of scope (possible future extensions).
- The separate project plan (`Smart Wi-Fi Sensing (CSI) - Project Plan.docx`) describes a **full progressive project** with three modules and a live demo.

### Modules (from the project plan)

| Module | Difficulty | What you build | Output |
|---|---|---|---|
| 1. CSI Acquisition and Channel Analyzer | Easy | Tx/Rx and PicoScenes setup, CSI capture, amplitude and phase plots; compare distance, obstacles, receiver location | Repeatable CSI platform with labeled plots |
| 2. Motion and Presence Sensing | Intermediate | Preprocessing, noise reduction, features (variance, std, mean change, signal energy), threshold or simple classifier | Presence: Yes/No and Motion: Moving/Stationary |
| 3. Indoor Localization | Advanced | 3 to 5 zones, labeled CSI dataset, features, k-NN or decision tree (no deep learning needed), accuracy evaluation | Predicted zone with accuracy results |
| Final system | Integration | All three in one workflow with a dashboard | Live CSI plot, presence, motion state, estimated zone; optional confidence and experiment log |

Suggested team split: Hardware and CSI team, Signal Processing team, Localization and Software team, with shared integration responsibility.

Software and hardware: Ubuntu Linux with PicoScenes (a lab or instructor-configured machine is fine), Python or MATLAB with NumPy, Matplotlib, and SciPy; a PicoScenes-compatible Wi-Fi card; a transmitter or access point. The Week 5 meeting introduces this activity.

EE angle: more signal processing and data work than circuit design. Good for understanding multipath and OFDM channels in practice.

## 3. Robust UWB First-Path Detection in Multipath Environments

A research proposal from Dr. Mousumi Roy (Visiting Researcher at ASU) to Dr. Ifana Mahbub (UT Dallas), dated July 22, 2026.

**Problem.** UWB ranging measures time of flight from the earliest arrival in the channel impulse response (CIR). Indoors, in cars, and in industrial spaces, the direct path can be weak or blocked while later reflections are stronger. Threshold or strongest-peak detectors then lock onto a delayed reflection, which gives positive range bias, instability, and large outliers. Noise-floor changes, interference, closely spaced paths, and receiver calibration make it worse.

**Proposed work.** A data-driven study that uses more of the CIR than peak amplitude: timing, signal quality, local CIR shape, neighboring path structure, and consistency across repeated measurements. Data comes from calibrated UWB measurements in line-of-sight, partial-blockage, and multipath settings, varying distance, orientation, hardware, antenna placement, channel, and operating conditions.

**How success is measured.** Lower mean and tail ranging error, fewer large positive outliers, better frame-to-frame stability, and a reliable low-confidence flag when the direct path is uncertain or missing. The goal is a method that generalizes across environments and device units and can run in real time on embedded hardware.

**Applications named.** Access control, asset tracking, indoor positioning, automotive sensing.

The proposal does not divide the work into student subprojects. The areas above (measurement, CIR analysis, detection method, evaluation, confidence, embedded suitability) are parts of one research effort.

Unknowns: which UWB hardware, whether it's open to RIDE students this semester, and who supervises day to day.

EE angle: measurement-driven signal processing research. The closest of the three tracks to a publishable result.

## Quick comparison of every option

| Option | Build hardware? | Main skill | Structure | Good fit if you want |
|---|---|---|---|---|
| Amplifier Circuit | Maybe (module, simulation, or own board) | Active RF circuit design | Defined by the course, scope still open | Analog and RF front-end depth |
| Beamforming Network | Yes, PCB | Passive microwave design, phase accuracy | Defined by the course | The core of the beamforming system and a visible demo |
| Antenna Design | Yes, PCB antenna | EM design and simulation | Defined by the course | Antennas and EM tools |
| RF Modeling | No | Circuit and EM simulation | Defined by the course, supports others | Simulation depth across every block |
| Phase Control | Possibly (MCU, switches) | Embedded control of RF hardware | Defined by the course | Firmware plus RF exposure |
| Wi-Fi CSI Sensing | Setup only | DSP, data, light ML | Three clear modules | Wireless signal processing with a live demo |
| UWB First-Path | Measurement setup | Signal processing research | One open-ended proposal | Research experience |

## Things that don't match between documents

- **Amplifier section number:** the course document figure lists the RF amplifier under ECS 2192/3192. Slide 13 tags the amplifier (and slide 12 the antenna) as ECS 4/3192.
- **Antenna type:** the course document says patch or Vivaldi. Slide 8 says ECS 3192 designs Vivaldi antennas.
- **Amplifier scope:** section 3.1 allows an existing module or a simulated architecture. Slide 3 describes RF circuit simulation for amplifier gain and stability. Slide 9 shows an off-the-shelf module. None of them says the group designs its own board.
- **Wi-Fi CSI scope:** optional intro activity in the course document vs a full three-module project in the separate plan.
- **Amplifier and beamforming split:** the instructor's update makes them separate projects, but the written documents still group them.
- **Phase states:** 22.5, 45, 90, and 180 degrees appear everywhere, but no document says whether they are fixed lines or bits of a switched phase shifter.
