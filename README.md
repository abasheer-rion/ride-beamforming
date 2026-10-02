# RF Direction Finder and Beam Steering at 5.8 GHz

UT Dallas RIDE, Fall 2026. Ayan Basheer, Dhruv Patel, Mamadou Balde.

This repo is where we keep everything for the project. Code, derivations, test
results, plots, course documents, weekly reports, handwritten notes. If it is
part of the project it goes in here so nothing gets lost and the final report
writes itself.

The project is an antenna array that figures out which direction a 5.8 GHz signal
is coming from, then steers its beam that way. Software and theory first.
Hardware later.

## The design

**Uniform rectangular array, 2x2, at 5.8 GHz.** Four elements in a square,
spaced 25.844 mm apart, which is half a wavelength. This is the proof of concept.
We scale to 4x4 when time and budget allow. The 4x4 has now been simulated in
full, and it fixes every main limit of the 2x2 (see below).

We started on a four element linear array and moved to the grid because a linear
array can only ever recover one angle. It is symmetric about its own axis so it
cannot tell a source above it from one below it. A grid measures phase along two
axes and gets azimuth and elevation both.

5.8 GHz is what the other groups in the class are on as well, so we stay in line
with them.

## What works so far

| Piece | State |
|---|---|
| 2x2 URA at 5.8 GHz | Working. Recovers azimuth and elevation |
| 4 element ULA baseline | Working, fully characterised |
| DOA: beamscan, MVDR, MUSIC | All three working |
| Beam steering | Working |
| Phased Array Toolbox cross check | Agrees with our own code to 3 decimals |
| Angle sweep (ULA) | Error doubles from broadside to 60 deg |
| SNR sweep (ULA) | Array breaks between -5 and -10 dB |
| Two source resolution (ULA) | MUSIC 5 deg, MVDR 12 deg, beamscan 40 deg |
| Multipath (ULA) | MUSIC collapses to 4 percent. Both fixes restore it |
| Angle and SNR sweeps on the 2x2 grid | Done. About 0.1 deg error at 20 dB. Grid costs about 5 dB of margin |
| Multipath on the 2x2 grid | Done. MUSIC collapses (0.14), fwd-back averaging fixes it (0.98). Beamscan fails here even without multipath |
| Two source resolution on the 2x2 | Done. Sources must differ along both grid axes. Then MUSIC separates them from 14 deg apart, otherwise never |
| Grating lobes (full wavelength spacing) | Done. One source shows up four times. Justifies 25.844 mm |
| 4x4 angle and SNR sweeps | Done. 0.022 deg at 20 dB, 4.5x better than the 2x2, and about 10 dB more margin |
| 4x4 two source resolution | Done. MUSIC separates sources from about 4 deg apart, including ones sharing an axis |
| 4x4 multipath | Done. Finds both paths with every method. FB averaging and spatial smoothing both work |
| Amplitude tapering (4x4) | Done. Chebyshev -20 dB is the best trade for a steered beam |
| Snapshot count (2x2) | First run done (20 trials). Needs about 100 snapshots at 0 dB. 300 trial rerun to do |
| Hardware | Parked. See `hardware/` |

Everything marked ULA was measured on the linear array, the original baseline.
Every 2x2 and 4x4 number can be regenerated from the scripts in `matlab/`, with
fixed random seeds, so they come out the same every time.

## Results worth knowing

**The phase step check.** One source at 30 degrees off broadside, half wavelength
spacing. Measured 90.00 degrees between neighbouring elements, which is exactly
what `pi*sin(theta)` predicts. Confirms the equation we are building everything on.

**The 2x2 grid gets elevation.** Source at azimuth 30, elevation 20. Estimated
azimuth 30.0, elevation 20.0. The linear array could not have produced that
second number at all.

**Resolution costs.** 2x2 gives a 60 degree azimuth beamwidth against 26 degrees
for 4x4 or for the four element linear array. Same four elements, spread over two
axes instead of one, so each axis gets half of them.

**The 2x2 has no sidelobes.** Two elements per axis cannot produce them. The 4x4
and the linear array both leak at 11.3 dB below the main lobe. Sidelobes are how a
signal from the wrong direction gets in, so this is a real advantage, not a
consolation prize.

**Algorithm ranking flips depending on the test.** On one source all three tie
exactly. On two independent sources MUSIC resolves eight times finer. On
multipath on the linear array, MUSIC collapses to 4 percent while plain beamscan
is untouched. There is no single best algorithm. On the 2x2, though, beamscan is
not a multipath fallback: its 60 degree beam cannot separate arrivals 57
degrees apart, so MUSIC with forward-backward averaging is the only thing that
works.

**The 2x2 two source rule.** Two sources can be separated only if they differ
along both axes of the grid, meaning different `sin(el)` and different
`cos(el)*sin(az)`. Sources at (20, 0) and (26.5, 40) differ in both angles and
still fail. On a MUSIC map the failure shows as a ridge instead of two peaks.

**Why 25.844 mm.** At full wavelength spacing one source produces four equally
tall MUSIC peaks, exactly where theory predicts the copies, and a beam steered
to 30 degrees gets a full height copy at -30. The copies appear once the spacing
passes lambda / (1 + sin of the steering angle).

**The 4x4 does what we said it would.** Error is 4.5x smaller (0.022 deg at
20 dB), which is exactly what the accuracy formula predicts:
`sqrt(16/4)` for more elements times 2.24 for the wider spread. Breakdown moves
from about -5 dB to about -15 dB, roughly 3x the range. Sources that share an
axis, impossible on the 2x2, separate from about 4 degrees apart. And spatial
smoothing, impossible on the 2x2, works.

**Tapering only clearly helps near broadside on a 4x4.** Chebyshev weights hit
their target sidelobe level exactly, for 4 to 8 degrees of extra beamwidth and
0.6 to 1.6 dB of gain. Steered to 30 degrees, every taper still leaks -10 to
-14 dB near the -90 degree edge, no better than uniform. For finding sources,
MUSIC beats any tapered beamscan.

## Numbers we are using

| Quantity | Value | Why |
|---|---|---|
| Carrier | 5.8 GHz | What the class is on. Anything saying 2.4 or 2.45 GHz is old. |
| Wavelength | 51.688 mm | lambda = c / f |
| Spacing | 25.844 mm | Half a wavelength. Any wider and you get grating lobes. |
| Geometry | 2x2 URA | Proof of concept. 4x4 simulated, built later. |
| Snapshots | 200 per estimate | Used in every sweep. At 0 dB, about 100 is the minimum. |

The 61 mm spacing in our old slides was for 2.45 GHz. Do not use it.

## The short version of the theory

A wave coming in at angle theta hits an element at position p after travelling an
extra `p * sin(theta)`, so it picks up an extra phase of

```
dphi = (2*pi/lambda) * p * sin(theta)
```

Stack those into a vector and you have the steering vector, which everything else
is built on. For a grid the same idea runs along both axes at once, so the
steering vector depends on azimuth and elevation instead of one angle.

Direction finding is asking which steering vector best explains what we measured.
Beamforming is the same thing backwards. Weight each element by the opposite
phase so they all line up and add.

Full working: [`docs/theory.md`](docs/theory.md)

## Where things live

```
matlab/          simulation code
docs/            theory, research notes, findings
docs/notes/      handwritten notes, scanned and typed up
docs/explainer/  the whole project explained, open index.html in a browser
experiments/     sweeps and the numbers they gave
results/         plots
reports/         weekly reports and the understanding summary
proposal/        how we picked this project
presentations/   decks
course/          documents handed out for the class
hardware/        Butler matrix plans, parked for now
```

## Running the code

**MATLAB Online.** Nothing to install. Upload `matlab/` to
<https://drive.matlab.com>, then open <https://matlab.mathworks.com> and run it.
Free on the UTD licence.

**Desktop MATLAB.** R2026a or newer. The toolbox version needs Phased Array
System Toolbox, Antenna Toolbox, Signal Processing Toolbox and DSP System
Toolbox, all free on the UTD licence.

`ula_5p8GHz_first_principles.m` needs no toolboxes at all. Read that one first.

For the 2x2 grid, `ura_2x2_single_source.m` is the walkthrough, and `run_all_2x2`
regenerates every 2x2 number and plot in about three minutes. The `ura_4x4_*`
scripts run the same tests on the 4x4 and plot them against the 2x2. They are
slower, and the two source one takes about an hour. Tapering needs the Signal
Processing Toolbox. What each file does, in plain words:
[`matlab/README.md`](matlab/README.md).

## Keeping records

Every finding gets a file in `docs/findings/` named `YYYY-MM-DD-title.md`. Say
what you changed, what number came out, what it means. Write down the things that
did not work too. Those are usually more useful later than the things that did.

Sweep numbers go in `experiments/` as CSV with a short note beside them. Plots go
in `results/`. Weekly reports go in `reports/`.

## What is next

Done so far: the 2x2 sweeps rerun with code (Sept 23), grating lobes, spatial
smoothing (impossible on the 2x2, works on the 4x4), every sweep on the 4x4, and
amplitude tapering.

Still to do:

1. **Channel errors.** Add realistic mismatch between elements (about +/-0.5 dB
   and +/-5 deg) and see how much MUSIC suffers, and what sidelobe level each
   taper really reaches. Every result so far assumes perfect hardware.
2. **Find it, then point back.** Estimate the direction, steer the beam back
   with that estimate, and measure how much power reaches the source as SNR
   drops. This is the whole project in one result.
3. **Range.** A link budget that turns "breaks at -15 dB SNR" into metres.
4. **Snapshot count.** Rerun with 300 trials.
5. **Close multipath.** The 4x4 passed easily with the echo 57 degrees away.
   Try 10 to 20 degrees, where the fixes should matter.
6. **Real patch elements.** Swap the ideal elements for a 5.8 GHz patch in
   Antenna Toolbox and see what mutual coupling does to the angle estimates.
7. **Hardware choices.** Phase shifter step size, and how much signal a Butler
   matrix loses between its fixed beams.
8. Ask the TA whether PCB fabrication comes out of the $100.

## Dates

| Item | Due | Weight |
|---|---|---|
| Weekly reports | Every Friday | 20% |
| Final presentation | 7 Dec 2026 | 40% |
| Final report, individual | 11 Dec 2026 | 25% |
