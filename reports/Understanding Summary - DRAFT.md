# Understanding Summary

**RIDE Fall 2026: Sub-6 GHz RF Beamforming and Wireless Sensing for UAV Communication**
**Group:** Beamforming Network
**Team:** Ayan Basheer, Dhruv Patel, Mamadou Balde
**Project:** RF Signal Direction Finder and Beam Steering System
**Date:** September 18, 2026

> Team notes, delete before submitting: this draft assumes 2.45 GHz, 1.6 mm FR-4, and a 4x4 Butler matrix (see `02 Project Selection/05 Proposal Review and Build Plan.md`). Change it if the team decides differently. Anything in [brackets] needs a check.

## 1. The overall RIDE system

This semester's RIDE project designs, simulates, fabricates, and measures a Sub-6 GHz RF system that can steer its beam electronically, as groundwork for future UAV communication links. The signal chain is:

RF source → RF amplifier (about 15 dB gain) → beamforming network → antenna array → steered beam

Each group owns one block: the RF amplifier, the beamforming network (our group), phase control and embedded software, antenna design, and RF modeling and simulation. All students take part in measurement. The semester covers the RF and antenna subsystems without physical UAV integration, and it ends with VNA and anechoic-chamber measurements that compare simulated and measured performance.

## 2. How beamforming works

An antenna array is several antennas spaced a fixed distance apart, usually half a wavelength. A signal arriving from an angle θ reaches each antenna at a slightly different time, which shows up as a phase difference between neighboring elements:

Δφ = 360° × (d / λ) × sin θ

With d = λ/2, this becomes sin θ = Δφ / 180°. Beam steering runs this in reverse: if the network adds a phase of n × Δφ to element n before combining, signals from angle θ add up in phase while signals from other directions partly cancel, so the array's response points toward θ. For four elements at half wavelength spacing, a progressive phase of 45° points the beam about 14.5° off broadside and 135° points it about 48.6° off broadside. The main beam of a four element array is about 26° wide at broadside.

Because the phase shifts come from transmission lines rather than from moving the antenna, the beam moves with no mechanical motion.

## 3. Transmission lines and phase

At GHz frequencies a PCB trace behaves as a transmission line, and its length sets the signal's phase: φ = 360° × L / λg, where λg is the wavelength on the board. λg is shorter than the free-space wavelength because of the substrate. On 1.6 mm FR-4 (εr ≈ 4.4) at 2.45 GHz, a 50 Ω microstrip line is about 3.1 mm wide and λg is about 67 mm, so a 45° phase shift takes about 8.4 mm of extra line. Small fabrication errors matter: 0.1 mm of line is about 0.5° of phase, and FR-4's dielectric constant varies from board to board.

We describe each part of the network with S-parameters: S11 (input match and return loss), |S21| (insertion loss and amplitude balance between paths), the phase of S21 (relative phase between paths), and isolation between ports. For a beamforming network the most important result is accurate relative phase between the paths to the antennas.

## 4. Our design: a 4x4 Butler matrix feeding a four element patch array

We have $100 for parts, so we chose a beamforming network that needs no switches in the RF path. A 4x4 Butler matrix is built entirely from microstrip lines:

- **Four 90° hybrid couplers (branch-line).** Each is a square of quarter-wave lines, two at 35.4 Ω and two at 50 Ω. It splits a signal into two equal halves 90° apart.
- **Two crossovers,** which let two lines cross with almost no coupling. They can be built from two hybrids in cascade.
- **Two fixed 45° phase-shift lines.**

Feeding any one of the four input ports excites all four antennas with equal amplitude and a progressive phase of +45°, -45°, +135°, or -135°, which produces beams at about +14.5°, -14.5°, +48.6°, and -48.6°. Neighboring beams overlap about 4 dB below their peaks, so together they cover roughly ±60°. Selecting a port with a small switch tree (three SPDT switches) steers the beam electronically. The network is passive and reciprocal, so it steers a transmitted beam and a received beam the same way, which ties our receive-side project back to the course's transmit system.

We will print four patch antennas on FR-4, spaced 61 mm (half a wavelength at 2.45 GHz), and also fabricate test coupons (a single hybrid, a single crossover, and a Wilkinson splitter for calibration) so each piece can be measured on its own before the full matrix.

## 5. Direction finding and beam steering

- **Amplitude comparison.** A power detector (AD8318 module) reads the power at each beam port through the switch tree. The two strongest neighboring beams bracket the source, and the ratio of their powers changes smoothly with angle. We will compute that ratio-vs-angle curve in MATLAB from our measured Butler S-parameters, check it in the chamber, and use it to turn two power readings into an angle.
- **Beam steering.** Once the direction is known, the system selects the beam closest to it.
- **Digital comparison (if the lab can loan SDRs).** Connect the antennas directly to coherent SDR channels and estimate direction in MATLAB with beam scan, MVDR, and MUSIC, then compare with the Butler result.

## 6. Plan and methods

1. Model the four element array and the ideal Butler matrix in MATLAB (Phased Array System Toolbox) and simulate signals from different angles with noise and phase errors.
2. Design the hybrid, crossover, and 45° lines in AWR or ADS, check the full layout with EM simulation, and design the patch antenna.
3. Order boards by about October 23 so they arrive for the Week 10 fabrication target.
4. Measure the coupons and the full matrix on the VNA, and load the measured S-parameters into the MATLAB model.
5. Test in the anechoic chamber with a transmitter at known angles from -60° to +60°, and report mean and worst-case angle error.
6. Build a standalone demo: a low-cost 2.4 GHz beacon (nRF24L01+ in constant-carrier mode) at an unknown angle, with a microcontroller that reads the four beams and reports the direction.
7. Repeat indoors to show the effect of multipath and Wi-Fi interference.
8. Optional: track a moving beacon or one mounted on a small UAV.

**Tools:** AWR or ADS for circuit and EM simulation, MATLAB (Python optional) for array modeling and processing, and the lab VNA, signal generator, spectrum analyzer, and anechoic chamber for measurement. Estimated parts cost is about $85 of the $100 budget, with test equipment borrowed from the lab.

## 7. What we expect to be hard

- **Phase accuracy on FR-4.** Fabricated phases will differ from simulation. We will measure every path and use the measured values, not the ideal ones.
- **Crossovers.** They are the most sensitive part of a Butler matrix, which is why they get their own test coupon.
- **Interference.** The power detector is broadband, so indoor Wi-Fi and Bluetooth will add to the reading. Accuracy data will come from the chamber.
- **Limits of the array.** Four fixed beams cover about ±60° in one plane only. Accuracy depends on how well we calibrate the ratio-vs-angle curve.

## 8. Questions for the instructor

- Is a receive-side direction finder built around a Butler matrix acceptable as our Beamforming Network project, in place of switched 22.5°/45°/90°/180° phase states?
- Does the lab pay for PCB fabrication, or does it come out of the $100?
- Can we borrow SDRs, SMA cables, 50 Ω terminations, and chamber time?
