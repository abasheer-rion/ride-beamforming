# Build Plan: RF Direction Finder on a $100 Budget

RF Signal Direction Finder and Beam Steering System (Beamforming Network, RIDE Fall 2026). Team: Ayan Basheer, Dhruv Patel, Mamadou Balde. Updated Sept 17, 2026.

**Constraints:** $100 per group. The course documents are a guide, not a spec, so the team picks the frequency, architecture, and parts. Anything the lab already owns gets borrowed, not bought.

Mamadou's proposal (`04 Team Proposal - RF Direction Finder.md`) stays the goal: find the direction of a signal with a four-antenna array, then steer toward it, simulated in MATLAB first and tested on real hardware. This plan is how to build that for under $100.

## Decisions to make ourselves (recommended)

| Decision | Recommendation | Why |
|---|---|---|
| Frequency | 2.45 GHz (2.4 GHz ISM band) | Cheapest parts, legal low-power test signals, FR-4 works fine, common drone band |
| Board | 1.6 mm FR-4 | What every cheap fab stocks |
| Array | 4 patch antennas, 61 mm apart (half wavelength) | We can print our own patches for a few dollars |
| Beamforming network | 4x4 Butler matrix | Forms 4 beams with copper only, no switches in the RF path |
| Beam selection | 3 SPDT switches (a 1-of-4 tree) driven by a microcontroller | About $5 of parts |
| Receiver | AD8318 power detector read by the microcontroller, plus the lab spectrum analyzer for accurate data | $11 for a standalone demo |
| Signal source | Lab signal generator; nRF24L01+ module as a battery beacon | $1.95 beacon, light enough for the optional drone demo |

## How the system works

```
        4 patch antennas, 61 mm apart
          |      |      |      |
   +----------------------------------+
   |        4x4 Butler matrix         |   4 hybrid couplers, 2 crossovers,
   |      (all microstrip copper)     |   2 fixed 45 deg lines
   +----------------------------------+
          |      |      |      |          beam ports: -48.6, -14.5, +14.5, +48.6 deg
   +----------------------------------+
   |   1-of-4 switch tree (3 x SPDT)  |   control lines from the MCU
   +----------------------------------+
                    |
            AD8318 power detector -> MCU ADC -> angle estimate, beam choice, display
```

**Beam steering.** A 4x4 Butler matrix connects each beam port to all four antennas with a different progressive phase (+45, -45, +135, -135 degrees). Picking a beam port picks the beam direction. The network is passive, so it works the same for transmitting: feed a port and the array radiates toward that port's angle.

| Beam port progressive phase | Beam angle (half-wavelength spacing) |
|---|---|
| +45 deg | +14.5 deg |
| -45 deg | -14.5 deg |
| +135 deg | +48.6 deg |
| -135 deg | -48.6 deg |

Neighboring beams cross about 4 dB below their peaks, so the four beams cover roughly -60 to +60 degrees.

**Direction finding.** Read the power at all four beam ports. The two strongest neighboring beams bracket the source, and the ratio of their powers (in dB) changes smoothly with angle. Build that ratio-vs-angle curve in MATLAB from the measured Butler S-parameters, check it in the chamber, and use it to turn two power readings into an angle. This is amplitude-comparison direction finding, the same idea radar monopulse uses.

**Digital direction finding (only if the lab loans SDRs).** Connect the antennas straight to coherent SDR channels, skip the Butler matrix, and run beam scan, MVDR, and MUSIC in MATLAB. Comparing that with the Butler result on the same antennas is a strong final-presentation result. Buying SDRs is out of budget: KrakenSDR is $775 and only tunes to 1766 MHz, a USRP B210 is $2,387 for 2 channels, and a USRP N310 is $20,826 for 4.

## Options compared under $100

| Option | What we buy for the RF network | Estimated total | Beams | Upside | Downside |
|---|---|---|---|---|---|
| **Butler matrix (recommended)** | Copper plus 3 SPDT switches | About $85 | 4 fixed | No switches in the RF path, lowest part count, published 2.4 GHz FR-4 designs to compare against | Beams are fixed; crossovers take care to get right |
| Switched phase lines, 2 bits (90 and 180 deg) | 12 SPDT switches plus spares | About $95 | 3 (0, +/-30 deg) | Closest to the course's phase states | Only 3 beams, switch loss adds up, lots of control wiring |
| Switched phase lines, 3 bits (add 45 deg) | 18 SPDT switches plus spares | About $100 | 7 | Finer steering | At or over budget with no margin for mistakes |

A published FR-4 Butler matrix at 2.4 GHz (IJERT, see sources) measured beams several degrees off from the ideal angles. That's normal for FR-4, and it's why we calibrate with measured data instead of trusting the ideal numbers.

## Bill of materials

Estimates as of Sept 17, 2026. Get real quotes before ordering.

| Item | Qty | Est. cost | Where |
|---|---|---|---|
| PCBs: Butler matrix, patch antenna, test coupons (single hybrid, single crossover, Wilkinson splitter, switch tree) | 3 designs, 5 copies each | About $45 landed | JLCPCB. US orders prepay tariffs at checkout (35% to 92.5% under their Sept 2026 policy), so check the quote. |
| SMA edge-mount jacks for 1.6 mm boards | 20-pack | $16.19 | eBay listing, free shipping |
| AD8318 log detector module (1 to 8000 MHz, -65 to +5 dBm, 7 to 15 V supply, -25 mV/dB) | 1 | $10.99 | Aideepen |
| AS179-92LF SPDT switch (SC-70, hand-solderable, 20 MHz to 3 GHz) | 5 (3 plus 2 spares) | About $5.50 plus shipping | LCSC ($1.09 each); compare DigiKey once shipping is counted |
| nRF24L01+ module (constant-carrier beacon) | 1 | $1.95 | ProtoSupplies |
| 0402/0603 capacitors and resistors (DC blocks, bias) | assorted | About $5 | Or lab stock |
| **Total** | | **About $85** | Leaves about $15 for shipping surprises or a small respin |

**Borrow from the lab:** VNA, signal generator, spectrum analyzer, power meter, anechoic chamber and positioner, SMA cables, 50 ohm terminations (needed on unused Butler ports during VNA tests), attenuators, bench supply, and an STM32 or Arduino (the phase-control group has STM32 boards).

**Biggest cost question for the TA:** does the lab pay for PCB fabrication or have a PCB mill? If it does, $45 frees up for 3 more AD8318s (read all four beams at once) or a switched-line version as a comparison.

For tiny test coupons, OSH Park is an option: $5 per square inch for 3 boards, 1.6 mm FR-4, US-made, free shipping, 9 to 12 days.

## Design numbers

2.45 GHz on 1.6 mm FR-4 (er 4.4). Closed-form estimates; confirm in AWR TXLine or ADS LineCalc and in EM simulation.

| Line | Use | Width | Quarter-wave length |
|---|---|---|---|
| 50 ohm | Ports, shunt arms of the hybrid, 45 deg lines | 3.06 mm | 16.8 mm |
| 35.4 ohm | Through arms of the branch-line hybrid | 5.22 mm | 16.4 mm |
| 70.7 ohm | Wilkinson splitter coupon | 1.62 mm | 17.2 mm |

- A 45 degree line is about 8.4 mm of extra 50 ohm line.
- A branch-line hybrid is a square of quarter-wave lines: two 35.4 ohm through arms and two 50 ohm shunt arms. Its two outputs are equal in power and 90 degrees apart.
- A crossover (0 dB coupler) can be built by cascading two branch-line hybrids. Simulate and measure it on its own coupon first, since it's the hardest part to get right.
- Element spacing is 61.2 mm. A 2.4 GHz patch on this board is about 38 mm wide, so it fits.

## Receiver and beacon notes

- **The AD8318 is broadband.** Indoors it also picks up Wi-Fi and Bluetooth at 2.4 GHz. Take accuracy data in the chamber. For indoor demos, use the spectrum analyzer (narrow resolution bandwidth) or add a 2.4 GHz bandpass filter.
- **Signal level check:** a 0 dBm beacon 2 m away loses about 46 dB in free space, so the detector sees roughly -46 dBm before antenna gain. That's well inside the AD8318's range.
- **Beacon:** the Arduino RF24 library has `startConstCarrier(level, channel)`, which makes the nRF24L01+ put out a steady carrier. Keep the channel inside 2.400 to 2.4835 GHz (the module can tune up to 2.525 GHz, which is outside the ISM band).
- **Detector supply:** the AD8318 module needs 7 to 15 V, not 5 V.

## Calibration

- Measure the fabricated Butler matrix on the VNA (every input-to-output pair, unused ports terminated in 50 ohm), load the measured phases and amplitudes into MATLAB, and compute the real beam patterns and the ratio-vs-angle curve from them.
- Measure the four antenna cables too (or use equal, phase-matched cables). At 2.45 GHz, 1 mm of coax is several degrees of phase.
- Neighboring patches couple to each other. Measure S21 between elements and add it to the model if the beams come out distorted.

## Test plan

1. Bench: signal generator into each beam port, spectrum analyzer on each antenna port, to confirm the Butler phases before any over-the-air test.
2. Chamber: transmitter on a fixed mast, array on the positioner, sweep -60 to +60 degrees in 5 or 10 degree steps. Record all four beam powers at each angle.
3. Build the measured ratio-vs-angle curve, then run the estimator on a second sweep and report mean and worst-case angle error.
4. Steering demo: select each beam and show received power peaking at the matching angle, and in transmit, feed each port and measure the pattern.
5. Standalone demo: nRF24 beacon at an unknown angle, MCU reads the four beams and reports the angle.
6. Indoor test to show the effect of multipath and Wi-Fi interference.
7. Optional: moving beacon, then the beacon on a small drone.

Set accuracy targets after the MATLAB model includes noise and fabrication error. Starting guess: within about 5 degrees near broadside in the chamber, worse toward +/-60 degrees.

## How this still covers the course topics

| Course topic | Where it shows up |
|---|---|
| Power division | Branch-line hybrids in the Butler matrix, plus a Wilkinson splitter coupon used for calibration |
| 50 ohm microstrip, electrical vs physical length | Every line in the matrix; quarter-wave sections and 45 degree lines |
| Phase shifters and phase states | Fixed 45 degree lines and the four beam phase states (+/-45, +/-135 degrees); switched beam selection |
| S-parameters, insertion and return loss | VNA measurements of each coupon and the full matrix |
| Integration with antennas | Our patch array |
| Beam-steering verification | Chamber sweep |

The difference from the course documents: fixed Butler beams in place of switched 22.5/45/90/180 degree states. Tell the TA early.

## Suggested roles

| Workstream | What it covers | Owner |
|---|---|---|
| RF network | Hybrid, crossover, 45 deg lines, full Butler matrix, coupons, AWR and EM simulation, VNA measurements | |
| Antennas and array | Patch design, array mount, element coupling, chamber setup (coordinate with ECS 3192) | |
| Algorithms, MCU, and demo | MATLAB model, ratio-vs-angle estimator, digital methods if SDRs appear, detector and switch firmware, beacon, standalone demo | |
| Shared | Weekly reports, chamber sessions, final presentation | Everyone |

## Timeline

Dates assume Week 15 is the week of Dec 7 (Week 1 started Aug 31).

| Weeks | Dates | Work |
|---|---|---|
| 3 to 4 | Sept 14 to Sept 25 | Understanding Summary (Sept 18). Lock 2.45 GHz, FR-4, Butler matrix. Order the AD8318, nRF24, and SMA jacks now (cheap, and firmware can start before boards exist). MATLAB model of the array and Butler beams. First hybrid design in AWR. |
| 5 to 7 | Sept 28 to Oct 16 | Crossover and 45 deg lines, full Butler EM simulation, patch design. Detector and beacon firmware on the bench with the signal generator. MATLAB ratio-vs-angle estimator with noise and phase errors. |
| 8 to 9 | Oct 19 to Oct 30 | Layout of all three boards, JLCPCB quote, order by about Oct 23. Build the array mount. |
| 10 to 11 | Nov 2 to Nov 13 | Boards arrive. Measure coupons, then the full matrix, on the VNA. Load measurements into MATLAB. Assemble the array and switch tree. |
| 12 to 14 | Nov 16 to Dec 4 | Chamber sweeps, accuracy numbers, standalone beacon demo, indoor test, optional drone. Thanksgiving is Nov 26, so keep that week light. |
| 15 | Dec 7 | Final presentation. Individual final report due Dec 11. |

## Risks and fallbacks

| Risk | Fallback |
|---|---|
| PCB quote comes in higher than $45 | Ask whether the lab covers fabrication; merge coupons onto one board; use OSH Park for the smallest coupon |
| Crossovers or the full matrix underperform | Coupons show which part is off; the direction estimate uses measured beams, so moderate errors still work |
| Wi-Fi interference indoors | Take data in the chamber; use the spectrum analyzer or a bandpass filter indoors |
| ECS 3192 antennas late or wrong size | We print our own patches anyway |
| No SDRs to borrow | Nothing depends on them; digital direction finding becomes a MATLAB-only comparison |

## Sources

- Course document and kickoff slides in `01 Course Materials`
- Printed 4x4 Butler matrix at 2.4 GHz on FR-4: https://www.ijert.org/printed-4x4-butler-matrix-for-beam-steering-and-mimo-applications-in-2.4-ghz-ism-band
- JLCPCB US tariff policy: https://jlcpcb.com/help/article/us-tariff-policy-faq
- Landed cost comparison, JLCPCB vs OSH Park: https://www.maskset.net/blog/2025/05/15/tariff-math-for-two-layer-prototype-pcbs-oshpark-vs-imported-fabs/
- OSH Park pricing: https://docs.oshpark.com/services/
- SMA edge-mount 20-pack: https://www.ebay.com/itm/353417513797
- AD8318 module: https://www.aideepen.com/products/1-8000mhz-ad8318-rf-logarithmic-detector-70db-rssi-measuring-power-meter-module-dc-7-15v
- AS179-92LF at LCSC: https://www.lcsc.com/product-detail/C83422.html
- nRF24L01+ module: https://protosupplies.com/product/nrf24l01-2-4ghz-rf-wireless-module/
- RF24 library (startConstCarrier): https://nrf24.github.io/RF24/classRF24.html
- KrakenSDR: https://www.crowdsupply.com/krakenrf/krakensdr
- USRP B210: https://www.ettus.com/all-products/ub210-kit/
- USRP N310: https://www.ettus.com/all-products/usrp-n310/
