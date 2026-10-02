# Beamforming Hardware Proposal

Oct 2, 2026 · Dhruv Patel

## Summary

We recommend building the 2x2 URA with 2-bit switched delay lines, for about $124, and treating coherent receivers as an optional add-on.

- **Switched delay lines** fit a grid, find and steer with one network, and match most of our simulation results.
- **A Butler matrix** costs about the same but has no beam straight ahead on a 2x2 and scales badly to 4x4.
- **One receiver per antenna** is the only way to run MUSIC on real data, at about $1,100 for the 2x2, so it needs a lab loan or a reduced one-bladeRF version.

## What the hardware has to do

The back-end must let a 2x2 URA at 5.8 GHz find a beacon's direction and steer its beam toward it.

- **Array:** 2x2 uniform rectangular array, 25.844 mm (half-wavelength) spacing. 4x4 is the upgrade path.
- **Two jobs:** direction finding (where is the beacon?) and beam steering (point the array at it).
- **Scope:** the class project covers the beamforming part only. Antennas are off-the-shelf 5.8 GHz units, and antenna and amplifier design are a later side project.
- **What our simulations assume:** amplitude and phase from every antenna at once (MUSIC/MVDR). Only one of the three options below provides that.

## The three options

All three sit between the antennas and the computer; they differ in whether they measure power only or power and phase.

1. **Butler matrix.** A passive board of couplers. Each output port is one fixed beam. A switch picks a port and a power detector measures it. Finds direction by comparing power between beams; steers only to those fixed beams.
2. **Switched delay lines.** Each antenna feeds RF switches that pick one of several trace lengths, setting its phase. Together the four phases point one steerable beam. A combiner joins the four, a power detector measures, a microcontroller sets the switches. Finds direction by sweeping the beam; holds the best setting to point.
3. **One receiver per antenna.** Each antenna has its own receiver, all on one clock, recording amplitude and phase. A computer runs MUSIC/MVDR and steers in software. This is what every simulation so far assumes.

## Technical comparison

Switched delay lines fit a URA best among buildable options; only per-antenna receivers reproduce the MUSIC results. Beam angles assume half-wavelength spacing, where a phase step Δ between neighbours steers to sin(angle) = Δ / 180°.

|  | Butler matrix | Switched delay lines | Receiver per antenna |
| --- | --- | --- | --- |
| Beams on the 2x2 | 4 fixed at (±30°, ±30°), none straight ahead | 2-bit: 9 (0°, ±30° per axis); 4-bit: about 15 per axis | Any direction |
| Beams on the 4x4 | 16 fixed (±14.5°, ±48.6° per axis) | 4-bit: 22.5° phase steps | Any direction |
| Fits a grid | Poorly: 1D devices, 4 needed for 2x2, 8 for 4x4 | Naturally: one phase per antenna | Naturally |
| Loss in gaps between beams | Up to 6 dB straight ahead on the 2x2 | Small with enough bits | None |
| Direction finding | Power ratio between beams, a few degrees | Beam sweep, beamscan-like, a few degrees | MUSIC/MVDR, about 0.1° (2x2, 20 dB) |
| Two sources at once | No | No (beam width 60° on 2x2) | Yes |
| Multipath fixes | None | None | FB averaging, spatial smoothing |
| Speed | One reading per beam port | One reading per phase setting | All channels at once |
| Signal loss | Low (passive) | Higher: about 0.5–1 dB per switch, 2 switches per bit | Not applicable (digital) |
| Points the beam | Fixed beams only | Yes, same hardware finds and points | Receive in software; transmit needs extra chains |
| Calibration | Fixed by the board | Measure each phase setting once on a VNA | Per-channel phase offsets, every power-up |
| Matches our simulations | Fixed-beam subset | Beamscan, patterns, grating lobes, tapering | All, including MUSIC |

## Cost on the 2x2

The Butler matrix and switched delay lines both land near $115–150; four coherent receivers cost about $1,100. Prices are single-unit list prices (US$) checked Oct 2, 2026, excluding tax and shipping; items marked ~ are estimates.

| Item | Butler matrix | Delay lines, 2-bit | Delay lines, 4-bit | Receivers (2 × bladeRF) |
| --- | --- | --- | --- | --- |
| 4 antennas, 5.8 GHz SMA dipole ($5.60 each) | $22.40 | $22.40 | $22.40 | $22.40 |
| RF switches | 1 SP4T PE42442A: $5.10 | 16 SPDT SKY13587 (~$0.79): ~$13 | 32 SPDT SKY13587: ~$25 | — |
| Power detector (AD8318 module) | ~$25 | ~$25 | ~$25 | — |
| Microcontroller (NUCLEO-F446RE) | $18.82 | $18.82 | $18.82 | — |
| Receivers | — | — | — | 2 × bladeRF 2.0 micro xA4: $1,080 |
| PCB fabrication (couplers, lines, combiner) | ~$25 | ~$25 | ~$30 | — |
| SMA connectors and cables | ~$20 | ~$20 | ~$25 | ~$20 |
| **Total (approx.)** | **~$116** | **~$124** | **~$146** | **~$1,122** |

- **Beacon:** the lab signal generator listed in the course document, so $0 in every option (a bladeRF can also transmit).
- **Butler and delay lines** both need FR-4 boards; JLCPCB lists 5 boards from $2, so cost is mostly shipping.
- **Cheaper receiver variant:** one bladeRF ($540) whose second channel is switched across three antennas (about $560 with a $5 SP4T). It measures real phase differences but needs a beacon that does not move.
- **Ruled out:** KrakenSDR ($749, 5 coherent channels) tunes only 24–1766 MHz, so 5.8 GHz needs extra downconverters; an ADALM-Pluto ($253) has one standard receive channel.

## Scaling to the 4x4

The passive options stay in the low hundreds of dollars at 4x4, while per-antenna receivers become impractical without a lab loan. Same price basis as above; all approximate.

|  | Butler matrix | Delay lines, 4-bit | Receivers |
| --- | --- | --- | --- |
| Antennas | 16 ($90) | 16 ($90) | 16 ($90) |
| Core hardware | 8 Butler 4x4 boards (4 per axis), 5 SP4T switches to make a 16-way switch (~$26) | 16 phase shifters = 128 SPDT switches (~$100), 16-way combiner | 16 coherent channels = 8 bladeRFs ($4,320) plus shared clocking |
| Control | 4 select lines | 64 switch lines (needs shift registers) | Software |
| Board complexity | High: crossovers on every Butler board | High: 16 shifter cells and long combiner | Low board count, hard clock sync |
| **Total (approx.)** | **~$200** | **~$300** | **~$4,500** |

The 4x4 Butler gives 16 fixed beams; the 4x4 with delay lines steers in 22.5° phase steps to any of about 15 × 15 directions.

## Risks and open questions

The largest risk is that the MUSIC results cannot be shown on hardware unless the lab lends coherent receivers.

- **Switch loss (delay lines):** about 0.5–1 dB per switch adds up; a 4-bit path crosses 8 switches. Measure on a VNA before committing to 4 bits.
- **FR-4 at 5.8 GHz:** lossy and its dielectric constant varies, so printed phases drift; each phase state needs measuring.
- **Butler gaps:** the 2x2 loses up to 6 dB straight ahead, exactly where a test beacon is usually placed.
- **Two-board receiver sync:** two bladeRFs share a clock but still need phase calibration at every power-up.
- **Timing:** the course outline puts fabrication around week 10, so the choice is needed within about two weeks.

Questions for the TA:

- [ ] Can we borrow a multi-channel coherent receiver or two SDRs?
- [ ] Does PCB fabrication come out of the $100 budget?
- [ ] Can we book the VNA, signal generator and anechoic chamber for testing?

## Recommendation and next steps

Build the 2x2 with 2-bit switched delay lines (about $124), and add a borrowed or single-bladeRF receiver experiment only if one is available.

- **Why delay lines:** the only buildable option that suits a grid, finds and steers with the same hardware, and matches our beamscan, pattern, grating-lobe and tapering results. 2-bit gives 9 beams at 0° and ±30° per axis, enough for the 2x2's 60° beam, with half the switch loss of 4-bit.
- **Why not Butler:** cheapest by $8, but it has no beam straight ahead on a 2x2 and needs 8 boards at 4x4.
- **Where receivers fit:** they are the only way to show MUSIC on real data. Treat them as an add-on: a lab loan, or one bladeRF switching across antennas (~$560).

1. Run the "switched delay lines on the URA" simulation: pointing error, gaps between the 9 beams, and the link margin left after switch loss.
2. Confirm the TA questions above.
3. Lay out one shifter cell and the 4-way combiner on FR-4; measure each phase state on the VNA.
4. Write the STM32 control: angle → switch bits, then a beam sweep that reads the AD8318.
5. Order parts and boards before week 10.

## Sources

Pages opened Oct 2, 2026. Estimates marked ~ in the tables (detector module, PCB shipping, connectors and cables) are not from these pages.

- [bladeRF 2.0 micro xA4](https://www.nuand.com/product/bladerf-xa4/) — $540, 47 MHz–6 GHz, 2×2, external clock sharing
- [KrakenSDR](https://www.krakenrf.com/product-page/krakensdr) — $749, 24–1766 MHz, 5 coherent channels
- [ADALM-PLUTO](https://www.digikey.com/en/products/detail/analog-devices-inc/ADALM-PLUTO/6624230) — $253.32
- [SKY13587-378LF SPDT switch](https://www.digikey.com/en/products/detail/skyworks-solutions-inc/SKY13587-378LF/6151934) — $1.09 (qty 1), $0.786 (qty 10), 20 MHz–6 GHz
- [SKY13585-679LF SPDT switch](https://jlcpcb.com/partdetail/C2649479) — 1–6 GHz, 0.65 dB insertion loss
- [PE42442A SP4T switch](https://www.digikey.com/en/products/detail/psemi/PE42442A-Z/4747403) — $5.10, 30 MHz–6 GHz
- [AD8318-EVALZ](https://www.digikey.com/en/products/detail/analog-devices-inc/AD8318-EVALZ/1166810) — $248.77 (official board; low-cost modules are used instead)
- [NUCLEO-F446RE](https://www.digikey.com/en/products/detail/stmicroelectronics/NUCLEO-F446RE/5347712) — $18.82
- [ANT-DB1-LCD-SMA antenna](https://www.digikey.com/en/products/detail/te-connectivity-linx/ANT-DB1-LCD-SMA/9607801) — $5.60, covers 5.72–5.88 GHz
- [JLCPCB](https://jlcpcb.com/) — FR-4 boards from $2 for 5
