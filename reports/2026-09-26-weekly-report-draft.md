# ECS 1192: "Beamforming" Group

**DATE:** September 26, 2026
**TO:** Nayan Sarker, Instructor
**FROM:** Ayan Basheer, Dhruv Patel, Mamadou Balde
**SUBJECT:** Weekly Report, 09/20/2026 - 09/26/2026

This week follows on from our preliminary report of September 20. The design is
unchanged: a 2x2 uniform rectangular array at 5.8 GHz with 25.844 mm spacing. We
worked through the action items from that report, and ran every test again on a
4x4 grid to see what scaling up actually buys us.

## ACTIONS TAKEN

- **Rewrote the 2x2 code so every result can be reproduced.** 12 shared helper
  functions in `matlab/lib/`, one script per experiment, and `run_all_2x2.m` to
  regenerate all of it. Every script uses a fixed seed. `matlab/README.md`
  explains how to rerun each result.
- **Refined the search below the half degree grid.** Last week we said the angle
  numbers were floored by the grid and understated the true error. That was
  right. At 20 dB SNR the 2x2 error went from 0.112 degrees to 0.15 once the
  estimates were refined.
- **Reran the 2x2 angle and SNR sweeps** with the new code (20 dB SNR, elevation
  20 degrees, 300 trials per point). RMSE is 0.13 degrees near broadside and
  0.21 degrees at 60 degrees off. The breakdown is still between -5 dB (12
  percent gross failures, down from 15) and -10 dB (73 percent).
- **Ran the two source resolution sweep on the 2x2**, the first item on last
  week's list. It came out worse than we expected, see Results.
- **Ran the grating lobe demo.** At full wavelength spacing, a source at +30
  degrees produces an identical copy at -30 degrees. For a beam steered to 30
  degrees, a grating lobe appears once the spacing passes 0.667 wavelengths.
  This is our documentation for why we chose 25.844 mm.
- **Reran the multipath test with 200 trials.** MUSIC with a coherent reflection
  now finds both arrivals 13.5 percent of the time, not the 0 in 100 we reported
  on September 20. Forward backward averaging still brings it up to 98.5
  percent.
- **Ran every test again on a 4x4 grid** (16 elements, same spacing) and
  compared it with the 2x2.

## RESULTS

**The 2x2 has a blind spot.** Two sources at the same elevation are never
separated, at any spacing we tried from 10 to 100 degrees apart (2 percent or
less). Two sources in the same grid column do little better, 29 percent at best.
The 2x2 only separates two sources when they differ in both azimuth and
elevation. With two elements on each axis, each axis can only place one source.

**2x2 against 4x4.**

| Test | 2x2 | 4x4 |
|---|---|---|
| Angle RMSE, broadside to +/-60 deg | 0.13 to 0.21 deg | **0.03 to 0.05 deg** (about 4.5x better) |
| RMSE at 20 dB SNR (az 30, el 20) | 0.15 deg | **0.03 deg** |
| Breakdown SNR | between -5 and -10 dB | **between -10 and -15 dB** (about 5 to 10 dB more margin) |
| Two sources at the same elevation, MUSIC | **never resolved** (2% or less at any separation from 10 to 100 deg) | resolved at 4 deg (99%) |
| Two sources in the same grid column, MUSIC | 29% or less, even at 10 deg | resolved at 6 deg (91% at 4 deg) |
| Two sources on a diagonal (MUSIC / MVDR / beamscan) | 14 / 28 / ~70 deg | 5.7 / 5.7 / 28 deg |
| Multipath, MUSIC coherent then with FB averaging | 13.5% then 98.5% | 96% then 99.5% (spatial smoothing: 100%) |
| Multipath, beamscan with independent sources | 11.5% | 100% |

## ACTIONS TO TAKE

- Decide between 2x2 and 4x4 for the build, using the table above.
- Find out why the multipath result moved from 0 percent to 13.5 percent. Check
  whether the trial count, the seed or the finer search explains it, then
  correct the September 22 note.
- Carried over from last week, not started yet:
  - Replace the ideal elements with a 5.8 GHz microstrip patch in Antenna
    Toolbox, and measure what mutual coupling does to the angle estimates.
  - Test amplitude tapering. It only matters at 4x4, which now looks more likely.
  - Reproduce the switched beam Butler matrix example at 5.8 GHz. The standard
    4 port Butler matrix feeds four elements in a line, so we need to work out
    what the grid version looks like before we build on it.
  - Confirm with the TA whether PCB fabrication comes out of the $100 budget.

## COMMENTS

The 4x4 run changed how we see the 2x2. We expected it to be a lower resolution
version of the same system. It is not. It has a structural blind spot: two
sources lying along one axis of the grid cannot be separated at any spacing. Any
claim we make about two sources on the 2x2 has to state their geometry.

The 4x4 removes that blind spot and improves accuracy about 4.5 times. It also
wins back the noise margin we said last week we were worried about losing, and
more. And it brings spatial smoothing back as a second multipath fix, so we
would not be relying on forward backward averaging alone. The 2x2 still does its
job as a proof of concept, but these results argue for moving to 4x4 sooner
than we planned.

The cost is compute now and hardware later. The 4x4 two source sweep takes about
65 minutes, against about 3 minutes for all of the 2x2 runs. Hardware cost
depends on the budget answer from the TA.

All code, CSVs and figures are in the repository.
