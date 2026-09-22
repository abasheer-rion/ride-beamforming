# ECS 1192: "Beamforming" Group

**DATE:** September 20, 2026
**TO:** Nayan Sarker, Instructor
**FROM:** Ayan Basheer, Dhruv Patel, Mamadou Balde
**SUBJECT:** Preliminary Report, RF Direction Finder and Beam Steering at 5.8 GHz

## PROJECT

Build an antenna array that works out which direction a 5.8 GHz signal is coming
from, then electronically steers its beam toward it. Following your direction we
have put software, theory and simulation first, with hardware as a secondary
track for later in the semester.

Current design is a **2x2 uniform rectangular array at 5.8 GHz** with half
wavelength element spacing of 25.844 mm. This is the proof of concept. We intend
to scale to 4x4 when time and budget allow.

5.8 GHz matches what the other groups are working at, so we stay consistent with
the rest of the class. Our earlier material used 2.45 GHz and 61 mm spacing and
has been retired.

## ACTIONS TAKEN

- Installed MATLAB R2026a with Phased Array System Toolbox, Antenna Toolbox,
  Signal Processing Toolbox, DSP System Toolbox, Communications Toolbox and RF
  Toolbox, all free on the UTD campus licence.
- Created a repository for the project at
  <https://github.com/abasheer-rion/ride-beamforming>. All code, derivations,
  sweep data, figures, notes and reports live there.
- Literature review on direction finding and beamforming: conventional beamscan
  (Bartlett), MVDR/Capon, and MUSIC. Derived the steering vector from path
  difference and wrote up the full derivation.
- Built the array model from the equations with no toolbox dependencies, then
  built a second version using Phased Array System Toolbox and checked them
  against each other on identical data. They agree to three decimal places.
- Verified the core hand calculation. A source 30 degrees off broadside at half
  wavelength spacing produces a 90.00 degree progressive phase shift between
  neighbouring elements, exactly as `dphi = pi*sin(theta)` predicts.
- Implemented all three direction finding algorithms plus conventional beam
  steering, and confirmed the computed weights put the main lobe on the source.
- Moved from a four element linear array to the 2x2 grid. A line is symmetric
  about its own axis, so it can never separate a source above the array from one
  below it. The grid measures phase along two axes and returns both angles. A
  source at azimuth 30, elevation 20 is estimated at azimuth 30.0, elevation 20.0.
- Ran five parameter sweeps, summarised below.

## RESULTS

**Accuracy against angle.** On the linear array, RMSE runs from 0.040 degrees at
broadside to 0.084 degrees at 60 degrees off, a factor of 2.12. The array is
least accurate exactly where it is pointed worst, because everything depends on
sin of the angle and sine flattens out near 90 degrees. Any accuracy figure we
quote needs the angle attached to it.

**Accuracy against SNR.** Error doubles for every 5 dB of signal lost, cleanly,
from +30 dB down to -5 dB. Below that the array hits a threshold and collapses
rather than degrading gently.

| SNR (dB) | 2x2 URA RMSE | 2x2 failures | 4 element ULA RMSE | ULA failures |
|---|---|---|---|---|
| -10 | 9.653 | 73% | 4.349 | 9% |
| -5 | 3.733 | 15% | 1.107 | 0% |
| 0 | 1.717 | 0% | 0.525 | 0% |
| +10 | 0.570 | 0% | 0.147 | 0% |
| +20 | 0.112 | 0% | 0.051 | 0% |

A failure here means the estimate missed by more than 5 degrees, so the peak
landed somewhere else entirely rather than being merely noisy.

**What the grid costs.** Moving four elements from a line into a square roughly
triples the angle error and pushes the breakdown threshold up by about 5 dB.
Azimuth beamwidth goes from 26 degrees to 60, because each axis now has two
elements instead of four. That figure goes straight into our link budget.

**What the grid buys.** Elevation, which the linear array could not produce at
all. The 2x2 also has no sidelobes, since two elements per axis cannot generate
them, where both the linear array and a 4x4 leak at 11.3 dB below the main lobe.
Sidelobes are how a signal from a completely wrong direction gets into the array,
so this is a genuine advantage at this size rather than a consolation.

**Resolving two sources.** This is where the algorithms finally differ. On the
linear array, MUSIC reliably separates sources 5 degrees apart, MVDR needs 12,
and conventional beamscan needs 40.

**Multipath.** A reflection is a coherent copy of the same signal, which makes the
covariance matrix rank deficient and breaks every subspace method. On the 2x2,
MUSIC drops from finding both arrivals every time to finding them zero times in
100. Forward backward averaging restores it completely. Spatial smoothing, the
other standard fix, is not available to us at this size because a 2x2 cannot be
cut into usable overlapping subarrays.

## COMMENTS

The most useful thing we learned was that the ranking of these algorithms is not
fixed. On a single source, and across the entire SNR range, beamscan, MVDR and
MUSIC agree to three decimal places, and from that alone you would conclude the
algorithm does not matter. With two independent sources MUSIC resolves eight
times finer than beamscan. With a coherent reflection MUSIC fails completely
while beamscan does not notice, because beamscan never assumed the sources were
independent. Any claim we make about accuracy has to name the conditions it
applies under.

Our binding constraint is element count. Four elements is enough to prove the
principle and not much more. It limits us to one or two sources in practice, it
sets the beamwidth, and on the 2x2 it removes one of the two standard multipath
repairs. Every one of those improves at 4x4, which is why we want to scale.

The one result that concerns us is the 5 dB of margin lost by going to a grid. If
the beacon and the array end up marginal in a real measurement, that is the first
place to look.

## ACTIONS TO TAKE

- Rerun the two source resolution sweep on the 2x2. With a 60 degree beamwidth
  we expect it to be much worse than the 5 degrees MUSIC managed on the line, and
  we should know by how much before promising anything.
- Rerun the angle sweep on a finer search grid. The current numbers are floored by
  the half degree grid resolution and understate the true error.
- Replace the ideal elements with a real 5.8 GHz microstrip patch modelled in
  Antenna Toolbox, and measure what mutual coupling does to the angle estimates.
- Deliberately set spacing to a full wavelength to produce grating lobes, as
  documentation for why 25.844 mm is the right choice.
- Test amplitude tapering. It trades sidelobe level against beamwidth, which
  matters at 4x4 even though the 2x2 has no sidelobes to suppress.
- Reproduce the switched beam Butler matrix example at 5.8 GHz to keep the
  hardware architecture moving in simulation.
- Confirm with the TA whether PCB fabrication comes out of the $100 budget.
