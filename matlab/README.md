# MATLAB code

Everything here simulates the array. No hardware, no toolboxes needed except
where a file says so.

## Start here

| If you want to... | Run this | Takes |
|---|---|---|
| Understand the maths, one line at a time | `ula_5p8GHz_first_principles.m` | seconds |
| Check the toolbox agrees with our maths | `ula_5p8GHz_toolbox.m` | seconds |
| See the 2x2 grid find a source in azimuth and elevation | `ura_2x2_single_source.m` | seconds |
| Regenerate **every** 2x2 number and plot | `run_all_2x2` | about 3 minutes |

Open MATLAB in this folder and type the name. Every script uses a fixed random
seed, so you get the same numbers every time you run it.

## The 2x2 scripts

Each one answers one question. Each writes its numbers to `experiments/`
and any plots to `results/`.

| Script | Question | Output |
|---|---|---|
| `ura_2x2_single_source.m` | Does the grid find one source, and what does the grid cost us in beamwidth? | two plots |
| `ura_2x2_angle_sweep.m` | How accurate is it as the source moves left to right? | `ura-2x2-angle-sweep.csv`, plot |
| `ura_2x2_snr_sweep.m` | How weak can the signal get before it breaks? Compared with the line of 4. | `ura-2x2-snr-sweep.csv`, plot |
| `ura_2x2_two_source.m` | Can it tell two transmitters apart? When not? | `ura-2x2-two-source.csv`, two plots |
| `ura_2x2_multipath.m` | What does a reflection do, and does forward-backward averaging fix it? | `ura-2x2-multipath.csv` |
| `run_all_2x2.m` | Runs all five in order. | all of the above |
| `ura_2x2_grating_lobes.m` | Why 25.844 mm? What goes wrong at a full-wavelength spacing? | two plots |

## The 4x4 scripts

The same tests on a 4x4 grid (16 elements, same spacing). Each one also loads
the 2x2 results and plots the two side by side. **They take longer:** 16
antennas instead of 4.

| Script | Question | Output | Runtime |
|---|---|---|---|
| `ura_4x4_angle_sweep.m` | Accuracy from -60 to +60 deg, vs the 2x2 | `ura-4x4-angle-sweep.csv`, plots | ~2 min |
| `ura_4x4_snr_sweep.m` | Where does it break, vs the 2x2 and the line of 4? | `ura-4x4-snr-sweep.csv`, plot | ~4 min |
| `ura_4x4_two_source.m` | Can it separate two sources, even on one axis? vs the 2x2 | `ura-4x4-two-source.csv`, two plots | **~65 min** |
| `ura_4x4_multipath.m` | Echoes, with FB averaging **and** spatial smoothing, vs the 2x2 | `ura-4x4-multipath.csv`, plot | ~15 min |
| `ura_spacing_sweep.m` | Spacing from lambda/4 to lambda on the 2x2 and 4x4: beam width, grating lobes, MUSIC accuracy | `ura-spacing-sweep.csv`, two plots | ~10 min |
| `ura_vivaldi.m` | Vivaldi elements (Antenna Toolbox EM stand-in): match, element pattern, array patterns, gain vs the TA targets, MUSIC accuracy vs angle | `ura-vivaldi-element.csv`, `ura-vivaldi-gain.csv`, `ura-vivaldi-doa.csv`, three plots | ~3 min |
| `ura_spacing_tolerance.m` | Fine sweep 0.40-0.60 lambda: grating lobe onset vs steering angle, accuracy, and the bias when the board is built off lambda/2 | `ura-spacing-tolerance.csv`, `ura-spacing-mismatch.csv`, two plots | ~2 min |
| `ura_gain_and_coverage.m` | Array gain, directivity (with a hand formula check), drop between beam steps vs phase bits, realised gain vs the 10 dB target | `ura-gain-vs-spacing.csv`, `ura-gain-vs-bits.csv`, two plots | ~10 s |
| `phase_shifter_2bit.m` | The 2-bit switched-line phase shifter (needs RF Toolbox): 50 ohm width and line lengths on FR4, S21/S11 of the four states, phase error across the band, and how FR4 and milling tolerances move the phase | `phase-shifter-lines.csv`, `phase-shifter-states.csv`, `phase-shifter-tolerance.csv`, two plots | ~10 s |
| `bandpass_filter.m` | The 5.8 GHz bandpass in front of the detector (needs RF Toolbox and RF PCB Toolbox): loss vs rejection for 3 and 5 resonators at 5-20% bandwidth on FR4, how FR4's εr spread moves the passband, the noise floor and range with two LNAs, and an EM check of a printed coupled-line filter | `bandpass-filter-designs.csv`, `bandpass-filter-tolerance.csv`, `bandpass-filter-em.csv`, three plots | ~8 min (~10 s with `run_em = false`) |
| `wilkinson_2way.m` | The 2-way Wilkinson for the combiner (needs RF Toolbox and RF PCB Toolbox): 50 / 70.7 ohm widths and arm length on FR4, quarter-wave vs 3/4-wave arms, what resistor inductance, resistor tolerance, unequal arms and the εr spread do, and an EM check of printed splitters | `wilkinson-lines.csv`, `wilkinson-sparams.csv`, `wilkinson-tolerance.csv`, `wilkinson-em.csv`, three plots | ~2 min (~5 s with `run_em = false`) |
| `ura_channel_errors.m` | Unequal antenna paths (random gain and phase per path): how MUSIC degrades, whether one broadside calibration fixes it, and 2x2 transmit steering with the real 2-bit states. Run `phase_shifter_2bit.m` first | `ura-channel-errors-doa.csv`, `ura-channel-errors-steering.csv`, plot | ~1 min |
| `ura_power_only_doa.m` | Direction finding with ONE power detector: rebuild R from the 64 two-bit settings, then beamforming / MVDR / MUSIC, against four full receivers and a simple loudest-setting sweep. One source vs SNR (random vs CW beacon), two sources, path errors with a power-only calibration. Run `phase_shifter_2bit.m` first | `power-only-snr.csv`, `power-only-two-source.csv`, `power-only-path-errors.csv`, three plots | ~5 min |
| `ura_method_comparison.m` | Beamforming vs MVDR vs MUSIC on our 2x2 (two-source pairs on a diagonal): resolution vs separation and SNR, snapshot count, correlated sources (with and without FB), MUSIC told the wrong source count, uncalibrated path errors, example spectra, run time (4x4 for reference) | five `method-comparison-*.csv`, six plots | ~3 min |
| `ura_find_then_steer.m` | The full loop with one detector: listen (64 settings), rebuild R, calibrate, MUSIC, then pick the best 2-bit setting and score the signal on the true target against the best possible setting. Run `phase_shifter_2bit.m` first | `find-then-steer.csv`, two plots | ~3 min |
| `ura_4x4_tapering.m` | Amplitude tapering (Hamming, Taylor, Chebyshev): sidelobes vs beamwidth vs gain, and whether it reveals a weak source | `ura-4x4-tapering.csv`, `ura-4x4-tapering-weak-source.csv`, two plots | ~10 s |

The two-source run is long because it searches the whole sky about 8,700
times with 16 antennas. Lower `n_trials` in its Settings block for a quick look.

Every script has a **Settings** block near the top: SNR, number of trials,
angles. Change one thing, rerun, compare. That is how every experiment in
this repo was made.

## How one trial works

Every 2x2 script repeats the same five steps. Once you know them you can read
any of the scripts.

```
 1. Where are the antennas?        ura_positions      four points, 25.844 mm apart
            |
 2. What does a source look like?  ura_steering       the phase it leaves on each antenna
            |
 3. What do the antennas receive?  simulate_array_data   source(s) + noise, 200 snapshots
            |
 4. Summarise it                   R = X*X'/K         a 4x4 matrix; everything reads this
            |
 5. Where is the source?           doa_spectrum       score every direction on a 0.5 deg grid
                                   scan_peaks         pick the tallest peak(s)
                                   refine_peak        zoom in to 0.0005 deg
```

A sweep runs those five steps a few hundred times with fresh noise each time,
then reports the average error (RMSE) and how often the estimate landed more
than 5 degrees away (a "gross failure").

## The helper functions in `lib/`

Small functions shared by every 2x2 script, so the maths is written once. Each
file starts with a comment explaining it in plain words.

| File | What it does |
|---|---|
| `ride_params.m` | The shared numbers: 5.8 GHz, wavelength, spacing, 200 snapshots |
| `ura_positions.m` | Where the elements sit. `(2,2)` is our grid, `(4,4)` the future one, `(4,1)` the old line |
| `ura_steering.m` | The steering vector, the one equation the whole project rests on |
| `simulate_array_data.m` | Fake antenna data: independent sources, or a coherent reflection |
| `doa_spectrum.m` | Beamscan, MVDR and MUSIC, same formulas as the ULA script |
| `fb_average.m` | Forward-backward averaging, the multipath fix |
| `make_scan_grid.m` | The list of directions to try |
| `scan_peaks.m`, `find_peaks_2d.m` | Pick the tallest peaks out of a 2D map |
| `refine_peak.m` | Zoom in on a peak. This fixes the old "grid floored" 0.00 results |
| `angular_error.m` | The true angle between two directions, used for pass/fail |
| `two_sources_resolved.m` | Did we find both sources? Same strict rule as the line sweep |
| `single_source_trials.m` | Runs N noisy trials of one source and scores them |

## Angle convention

The array face is the y-z plane. Broadside, straight in front, is +x.

- **Azimuth** is left and right, measured from broadside toward +y.
- **Elevation** is up and down, measured from horizontal toward +z.

Both are 0 straight ahead. This matches `docs/theory.md` section 9.

For the ULA scripts, "theta from broadside" is the same thing as azimuth at
elevation 0.

## Things that catch people out

- **Rows and columns flip between our code and the toolbox.** Our code stores
  data as elements x snapshots. The Phased Array Toolbox wants snapshots x
  elements. See `ula_5p8GHz_toolbox.m`.
- **A 0.5 degree grid cannot show errors below 0.25 degrees.** They come out as
  0.00. The 2x2 scripts report both the grid answer and the zoomed-in answer so
  you can see the difference.
- **MUSIC needs to be told how many sources there are.** That is the last
  argument to `doa_spectrum`. Tell it the wrong number and the answer is wrong.
- **Plots come out in light mode** even if your MATLAB is dark, so they paste
  cleanly into reports. That needs R2025a or newer. On older MATLAB delete the
  `theme(...)` lines.
