# RF Quick Reference

Formulas and numbers for the Sub-6 GHz project. The numbers are closed-form estimates (Pozar's microstrip equations, zero copper thickness, no dispersion). Confirm dimensions in TXLine or LineCalc and in EM simulation before layout.

## Wavelength and phase

- Free-space wavelength: lambda0 = c / f
- Guided wavelength on microstrip: lambda_g = lambda0 / sqrt(eps_eff)
- Phase of a line: phi = 360 x L / lambda_g (degrees)
- Extra length for a phase step: dL = (dphi / 360) x lambda_g
- Group delay: tau = -d(phi) / d(omega)
- A delay line's phase scales with frequency. A 90 degree line at f0 is 85.5 degrees at 0.95 f0 and 94.5 degrees at 1.05 f0, so a phase target only means something at a stated frequency.

## Matching and loss

- Reflection coefficient: Gamma = (ZL - Z0) / (ZL + Z0)
- Return loss: RL = -20 log10 |S11| (reported as a positive dB number)
- Insertion loss: IL = -20 log10 |S21|
- VSWR = (1 + |Gamma|) / (1 - |Gamma|)
- S11 of -10 dB means |Gamma| = 0.316, VSWR of about 1.92, and 10% of the power reflected

## Wilkinson divider (equal split)

- Two quarter-wave arms of sqrt(2) x Z0 = 70.7 ohm
- Isolation resistor of 2 x Z0 = 100 ohm between the two outputs
- Ideal split: -3.01 dB per output for 1-to-2, -6.02 dB per output for 1-to-4, plus real line loss
- Ideal outputs are in phase, matched, and isolated from each other

## Array steering (uniform linear array)

- Progressive phase between neighboring elements: dphi = 360 x (d / lambda0) x sin(theta0)
- With d = lambda0 / 2: sin(theta0) = dphi / 180, with dphi in degrees
- No grating lobes as long as d < lambda0 / (1 + |sin theta0|)

| Progressive phase | Beam angle off broadside (d = lambda0/2) |
|---|---|
| 22.5 deg | 7.2 deg |
| 45 deg | 14.5 deg |
| 90 deg | 30.0 deg |
| 180 deg | 90 deg (endfire, grating lobe) |

## Amplifier stability and gain

- Delta = S11 S22 - S12 S21
- Rollett factor: K = (1 - |S11|^2 - |S22|^2 + |Delta|^2) / (2 |S12 S21|)
- Unconditionally stable when K > 1 and |Delta| < 1, checked at every frequency where the device has gain
- Single-test alternative: mu = (1 - |S11|^2) / (|S22 - Delta x conj(S11)| + |S12 S21|) > 1
- Maximum available gain (K > 1): MAG = |S21 / S12| x (K - sqrt(K^2 - 1))
- P1dB: the power level where gain has dropped 1 dB below its small-signal value
- OIP3: the extrapolated output power where third-order intermod products would equal the fundamental. A simple third-order model puts it about 10 dB above output P1dB; real parts vary.
- PAE = (Pout - Pin) / PDC

## Microstrip numbers (estimates)

| Board | Freq | 50 ohm width | eps_eff | lambda_g | Extra length for 22.5 / 45 / 90 / 180 deg | Phase error per 0.1 mm | Wilkinson 70.7 ohm width, quarter-wave length | lambda0/2 spacing |
|---|---|---|---|---|---|---|---|---|
| FR-4, er 4.4, 1.6 mm | 2.4 GHz | 3.06 mm | 3.33 | 68.5 mm | 4.3 / 8.6 / 17.1 / 34.2 mm | 0.53 deg | 1.62 mm, 17.5 mm | 62.5 mm |
| FR-4, er 4.4, 1.6 mm | 3.5 GHz | 3.06 mm | 3.33 | 46.9 mm | 2.9 / 5.9 / 11.7 / 23.5 mm | 0.77 deg | 1.62 mm, 12.0 mm | 42.8 mm |
| FR-4, er 4.4, 1.6 mm | 5.8 GHz | 3.06 mm | 3.33 | 28.3 mm | 1.8 / 3.5 / 7.1 / 14.2 mm | 1.27 deg | 1.62 mm, 7.3 mm | 25.8 mm |
| RO4003C, er 3.55, 0.813 mm | 2.4 GHz | 1.82 mm | 2.78 | 74.9 mm | 4.7 / 9.4 / 18.7 / 37.5 mm | 0.48 deg | 0.99 mm, 19.1 mm | 62.5 mm |
| RO4003C, er 3.55, 0.813 mm | 3.5 GHz | 1.82 mm | 2.78 | 51.4 mm | 3.2 / 6.4 / 12.8 / 25.7 mm | 0.70 deg | 0.99 mm, 13.1 mm | 42.8 mm |
| RO4003C, er 3.55, 0.813 mm | 5.8 GHz | 1.82 mm | 2.78 | 31.0 mm | 1.9 / 3.9 / 7.7 / 15.5 mm | 1.16 deg | 0.99 mm, 7.9 mm | 25.8 mm |

Notes:

- FR-4's dielectric constant varies between boards and vendors, and FR-4 is lossier than Rogers material, which matters more at 5.8 GHz. Example: a 180 degree line at 2.4 GHz on FR-4 comes out between about 176 and 184 degrees as er ranges from 4.2 to 4.6.
- Illustrative power budget: a 0 dBm source plus 15 dB of gain gives +15 dBm; an ideal 1-to-4 split leaves about +9 dBm per element before line, switch, and connector loss.

## Reading

- Pozar, *Microwave Engineering* (4th ed.): ch. 2 to 4 (transmission lines, microstrip, S-parameters), ch. 5 (matching), ch. 7 (Wilkinson and couplers), ch. 10 (noise and nonlinear distortion), ch. 11 and 12 (active devices, amplifier design)
- Balanis, *Antenna Theory*: the arrays chapter (array factor, steering, grating lobes)
- Gonzalez, *Microwave Transistor Amplifiers*: amplifier stability and matching in more depth
- scikit-rf, a Python library for VNA data and S-parameter math: https://scikit-rf.readthedocs.io
- Mini-Circuits AN60-064, PGA-103+ stabilizing network: https://www.minicircuits.com/appdoc/AN60-064.html
- Infineon BFP740 SiGe transistor: https://www.infineon.com/part/BFP740

## Butler matrix and branch-line numbers (2.45 GHz, 1.6 mm FR-4, er 4.4)

| Line | Use | Width | Quarter-wave length |
|---|---|---|---|
| 50 ohm | Ports, hybrid shunt arms, 45 deg lines | 3.06 mm | 16.8 mm |
| 35.4 ohm (Z0 / sqrt 2) | Hybrid through arms | 5.22 mm | 16.4 mm |
| 70.7 ohm | Wilkinson arms | 1.62 mm | 17.2 mm |

- Branch-line hybrid: square of quarter-wave lines; outputs equal in power and 90 degrees apart; the fourth port is isolated.
- 4x4 Butler matrix: 4 hybrids, 2 crossovers, 2 fixed 45 degree lines. Output progressive phases +/-45 and +/-135 degrees, giving beams at +/-14.5 and +/-48.6 degrees with half wavelength spacing. Neighboring beams cross about 4 dB below peak.
- Half wavelength at 2.45 GHz: 61.2 mm. Free-space path loss at 2 m: about 46 dB.
