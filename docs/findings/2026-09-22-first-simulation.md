# 2026-09-22: the array model works, and the 90 degree hand calculation is correct

**Status:** verified in MATLAB Online. Numbers below are real output, not predicted.

## What was run

Four-element uniform linear array at 5.8 GHz with half-wavelength spacing. One
narrowband source at 30 degrees from broadside, 200 snapshots, 20 dB SNR, fixed
random seed. Written from the equations, no toolboxes involved.

## Output

```
lambda = 51.688 mm    d = 25.844 mm
phase step between neighbours at 30 deg = 90.00 deg

true +30.000 | beamscan +30.070 | mvdr +30.060 | music +30.070

steer to +30.07 deg: weight phase step = +90.19 deg
```

## What it means

**The hand calculation is right.** With `d = lambda/2`, the phase step between
neighbouring elements is `pi * sin(theta)`, which at 30 degrees is exactly 90
degrees. The simulation returns 90.00. The equation in our notes is confirmed.

**All three direction finding methods work.** Beamscan, MVDR and MUSIC all land
within 0.07 degrees of the true 30 degrees. At 20 dB SNR with a single source,
there is nothing to choose between them on accuracy. The difference shows up in
the shape of the spectrum, not the peak location.

**Steering is the same equation backwards.** The beamforming weights come out
with a 90.19 degree phase step, matching the phase the arriving wave imposed.
The array points at the source by reproducing the phase pattern the source
created. That is the whole project in one line.

## What the plots show

**DOA spectra.** Beamscan is a wide bump roughly 26 degrees across, which is the
array's natural beamwidth at four elements. MVDR is noticeably sharper. MUSIC is
a narrow spike. All three peak at 30. This single figure is the argument for
using MUSIC when sources are close together.

**Beam pattern.** Unsteered weights put the main lobe at 0 degrees. Steered
weights move it onto the source at 30. Sidelobes are visible at about -12 dB.

Figures: `ride_doa_spectra_5p8GHz.png` and `ride_beam_steered_5p8GHz.png`,
currently in MATLAB Drive. Copy them into `results/`.

## Caveats, stated honestly

- This was run as a condensed version typed into the MATLAB Online command
  window. The full `matlab/ula_5p8GHz_first_principles.m` has not yet been run
  start to finish, though the mathematics in it is what produced these numbers.
- `matlab/ula_5p8GHz_toolbox.m` has not been run at all. Until it is, we have
  not independently checked our equations against MathWorks' implementation.
- Single source, no multipath, no coherent arrivals, isotropic elements, perfect
  calibration. Every one of those assumptions is optimistic and each is worth
  breaking deliberately in a later experiment.
- 20 dB SNR is generous. The interesting question is where each algorithm falls
  apart, and that has not been tested.

## Next

Run the toolbox version and check it agrees. If it does, the model is trustworthy
and the parameter sweeps can start.
