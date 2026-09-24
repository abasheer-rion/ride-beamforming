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
We scale to 4x4 when time and budget allow.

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
| Angle and SNR sweeps on the 2x2 grid | Done. Grid costs about 5 dB of margin |
| Multipath on the 2x2 grid | Done. MUSIC goes to zero, fwd-back averaging fixes it |
| Two source resolution on the 2x2 | Done. Cannot separate sources sharing an elevation, at any separation |
| Hardware | Parked. See `hardware/` |

Everything marked ULA was measured on the linear array. Those numbers are the
baseline. The physics carries over but the numbers do not, so they need rerunning
on the grid.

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
multipath MUSIC collapses to 4 percent while plain beamscan is untouched. There
is no single best algorithm.

## Numbers we are using

| Quantity | Value | Why |
|---|---|---|
| Carrier | 5.8 GHz | What the class is on. Anything saying 2.4 or 2.45 GHz is old. |
| Wavelength | 51.688 mm | lambda = c / f |
| Spacing | 25.844 mm | Half a wavelength. Any wider and you get grating lobes. |
| Geometry | 2x2 URA | Proof of concept. 4x4 later. |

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
regenerates every 2x2 number and plot in about three minutes. What each file
does, in plain words: [`matlab/README.md`](matlab/README.md).

## Keeping records

Every finding gets a file in `docs/findings/` named `YYYY-MM-DD-title.md`. Say
what you changed, what number came out, what it means. Write down the things that
did not work too. Those are usually more useful later than the things that did.

Sweep numbers go in `experiments/` as CSV with a short note beside them. Plots go
in `results/`. Weekly reports go in `reports/`.

## What is next

1. ~~Rerun the sweeps on the 2x2 grid.~~ Done Sept 23, code in `matlab/`,
   `run_all_2x2` regenerates everything. Rerun results are in the
   `experiments/ura-2x2-*.csv` files and the plots in `results/`.
2. Spatial smoothing on a 2x2 is going to be a problem. On four elements in a line
   it already costs an element. On a 2x2 there is almost nothing to smooth over.
   Find out how bad it is.
3. Set the spacing to a full wavelength on purpose so the grating lobes show up.
   That plot is the argument for 25.844 mm.
4. Swap the ideal elements for a real 5.8 GHz patch in Antenna Toolbox and see
   what mutual coupling does to the angle estimates.
5. Try amplitude tapering, from Dhruv's notes. Sidelobes down, main lobe wider.
   Worth measuring rather than guessing, though the 2x2 has no sidelobes to fix
   so this matters more at 4x4.

## Dates

| Item | Due | Weight |
|---|---|---|
| Weekly reports | Every Friday | 20% |
| Final presentation | 7 Dec 2026 | 40% |
| Final report, individual | 11 Dec 2026 | 25% |
