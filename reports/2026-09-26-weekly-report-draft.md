# ECS 1192: "Beamforming" Group

**DATE:** September 26, 2026
**TO:** Nayan Sarker, Instructor
**FROM:** Ayan Basheer, Dhruv Patel, Mamadou Balde
**SUBJECT:** Weekly Report, 09/20/2026 - 09/26/2026

## ACTIONS TAKEN

- Changed the operating frequency from 2.45 GHz to **5.8 GHz**. At that
  frequency the wavelength is 51.688 mm, so half-wavelength element spacing is
  **25.844 mm**. This matches the other groups in the class.
- Refocused the project on theory and simulation, as the instructor asked. Set
  up MATLAB R2026a with the Phased Array, Antenna, Signal Processing, DSP,
  Communications and RF toolboxes. Created the GitHub repository.
- Built a 4-element linear array from first principles. The results matched the
  hand calculation, with a 90.00 degree phase step for a source at 30 degrees.
  The code agreed with the Phased Array Toolbox to 3 decimal places.
- Implemented beamscan, MVDR and MUSIC, then ran angle, SNR and two-source
  sweeps on the linear array as a baseline. MUSIC resolved 2 sources 5 degrees
  apart, MVDR 12 degrees and beamscan 40 degrees.
- **Moved the design to a 2x2 uniform rectangular array** so it can estimate
  both azimuth and elevation. We confirmed that a source at az 30, el 20 is
  estimated as az 30.0, el 20.0.
- **Wrote reproducible code for every 2x2 result:**
  - 12 shared helper functions in `matlab/lib/`, one script per experiment, and
    `run_all_2x2.m` to regenerate everything.
  - Every script uses a fixed seed.
  - Estimates are now refined below the 0.5 degree scan grid, so small errors
    no longer show up as "0.00".
- **Reran the 2x2 sweeps with this code** (SNR 20 dB, el 20 degrees, 300
  trials):
  - **Angle sweep:** RMSE is 0.13 degrees near broadside and rises to 0.21
    degrees at +/-60 degrees.
  - **SNR sweep:** it breaks between -5 dB (12% gross failures) and -10 dB
    (73%).
- **Grating lobe demo:** we ran the 2x2 at a full-wavelength spacing, and a
  source at +30 degrees produces an identical copy at -30 degrees. For a beam
  steered to 30 degrees, a grating lobe appears once the spacing exceeds
  0.667 lambda. This documents why we chose 25.844 mm.
- **Ran every test again on a 4x4 grid** (16 elements, same spacing) and
  compared it with the 2x2:

| Test | 2x2 | 4x4 |
|---|---|---|
| Angle RMSE, broadside to +/-60 deg | 0.13 to 0.21 deg | **0.03 to 0.05 deg** (about 4.5x better) |
| RMSE at 20 dB SNR (az 30, el 20) | 0.15 deg | **0.03 deg** |
| Breakdown SNR | between -5 and -10 dB | **between -10 and -15 dB** (about 5-10 dB more margin) |
| Two sources at the same elevation, MUSIC | **never resolved** (2% or less at any separation from 10 to 100 deg) | resolved at 4 deg (99%) |
| Two sources in the same grid column, MUSIC | 29% or less, even at 10 deg | resolved at 6 deg (91% at 4 deg) |
| Two sources on a diagonal (MUSIC / MVDR / beamscan) | 14 / 28 / ~70 deg | 5.7 / 5.7 / 28 deg |
| Multipath, MUSIC coherent then with FB averaging | 13.5% then 98.5% | 96% then 99.5% (spatial smoothing: 100%) |
| Multipath, beamscan with independent sources | 11.5% | 100% |

## ACTIONS TO TAKE

- **Decide between 2x2 and 4x4 for the build**, using the table above. The 2x2
  cannot separate two sources that lie along the same row or column of the
  grid.
- Explain why the 2x2 multipath numbers differ. The Sept 22 note records 0% for
  MUSIC with a coherent reflection (100 trials), but the rerun gives 13.5% (200
  trials). Check whether the cause is the trial count, the seed or the sub-grid
  refinement, and then correct the note.
- Replace the isotropic elements with a 5.8 GHz microstrip patch in Antenna
  Toolbox, and quantify how mutual coupling affects the estimates.
- Reproduce the MathWorks switched-beam Butler matrix example at 5.8 GHz.
- Meet with the TA to confirm whether PCB fabrication comes out of the $100
  budget.

## COMMENTS

The 4x4 run changed our view of the 2x2. We expected the 2x2 to be a
lower-resolution version of the same system. In fact it has a structural blind
spot. With only 2 elements along each axis, it cannot separate 2 sources that
lie along 1 axis of the grid, at any separation. It only succeeds when the
sources differ in both azimuth and elevation.

The 4x4 removes that blind spot. It also improves accuracy about 4.5x and adds
5-10 dB of noise margin. It brings back spatial smoothing as a second multipath
fix, so we no longer rely on forward-backward averaging alone. The 2x2 still
works as a proof of concept. Any claim about 2 sources has to state their
geometry, though, and that argues for moving to 4x4 sooner than planned.

The 4x4 costs compute: the two-source sweep takes about 65 minutes against
about 3 minutes for all of the 2x2 runs. Hardware cost comes next once we know
the budget.

All code, CSVs and figures are in the repository. `matlab/README.md` explains
how to regenerate each result.
