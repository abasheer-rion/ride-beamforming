# RF Direction Finder and Beam Steering at 5.8 GHz

Sub-6 GHz beamforming network. UT Dallas RIDE, Fall 2026.

A four-element antenna array that works out which direction a 5.8 GHz signal is
coming from, then electronically points its beam at that direction. Simulation
and theory first, hardware second.

**Team:** Ayan Basheer, Dhruv Patel, Mamadou Balde

---

## Status

| Piece | State |
|---|---|
| 5.8 GHz four-element ULA model | Working, verified in MATLAB |
| Direction of arrival: beamscan, MVDR, MUSIC | Working, all three within 0.07 deg |
| Conventional beam steering | Working, main lobe lands on the source |
| Phased Array System Toolbox version | Run, agrees with the from-scratch version to 3 decimals |
| Angle sweep and error statistics | Done. Error doubles broadside to 60 deg |
| Multipath and coherent sources | Not started |
| Hardware | Deferred. See `hardware/` |

## First result, 22 Sept 2026

Four elements, half-wavelength spacing, one source at 30 degrees, SNR 20 dB:

```
lambda = 51.688 mm    d = 25.844 mm
phase step between neighbours at 30 deg = 90.00 deg

true +30.000 | beamscan +30.070 | mvdr +30.060 | music +30.070

steer to +30.07 deg: weight phase step = +90.19 deg
```

The 90 degree phase step matches the hand calculation exactly. The steering
weights come back out at the same 90 degree step, which is the core idea of the
whole project: the phase the arriving wave puts on the array is the phase you
feed back in to point at it.

## The parameters, and why

| Quantity | Value | Reason |
|---|---|---|
| Carrier | 5.8 GHz | Chosen Sept 2026. Earlier material saying 2.4 or 2.45 GHz is out of date. |
| Wavelength | 51.7 mm | lambda = c / f |
| Element spacing | 25.9 mm | lambda / 2. Largest spacing with no grating lobes over the full field of view. |
| Elements | 4 | Project constraint. Sets a beamwidth of roughly 26 degrees. |

Old material using 61 mm spacing was designed around 2.45 GHz. Do not reuse it.

## The equations

A plane wave from angle theta reaches element n at position p_n with an extra
path length of `p_n * sin(theta)`, so an extra phase of

```
dphi_n = (2*pi/lambda) * p_n * sin(theta)
```

Stack those into a vector and you get the steering vector, which is the one
object everything else is built from:

```
a(theta) = exp( 1j * (2*pi/lambda) * p * sin(theta) )
```

With `d = lambda/2` the step between neighbours simplifies to `pi * sin(theta)`,
which at 30 degrees is exactly 90 degrees.

Direction finding asks which `a(theta)` best explains the measured data.
Beamforming runs the same equation backwards: weight each element by the
conjugate phase so all four add coherently toward the chosen direction.

Full derivation with every step: [`docs/theory.md`](docs/theory.md)

## Repo layout

```
matlab/        simulation code
docs/          theory, research notes, and dated findings
results/       plots and exported figures
experiments/   parameter sweeps and their numbers
hardware/      Butler matrix and PCB work, deferred for now
```

## Running it

Two ways, no difference in the answers.

**MATLAB Online**, nothing to install, works in a browser on the UTD campus
licence: upload `matlab/` to MATLAB Drive at <https://drive.matlab.com>, open
<https://matlab.mathworks.com>, and run the script.

**Desktop MATLAB**, R2026a or later. Needs MATLAB plus, for the toolbox
version, Phased Array System Toolbox, Antenna Toolbox, Signal Processing
Toolbox and DSP System Toolbox. All free on the UTD campus licence.

`ula_5p8GHz_first_principles.m` needs no toolboxes at all. Every equation is
written out by hand, so it runs anywhere and it is the one to read first.

## Recording findings

One file per finding in `docs/findings/`, named `YYYY-MM-DD-short-title.md`.
Say what you changed, what number came out, and what it means. A finding that
disproves something is worth more than one that confirms it, so write those down
too.

Numbers from parameter sweeps go in `experiments/`, plots in `results/`.

## What comes next

1. Run the Phased Array toolbox version and confirm it agrees with the
   hand-written one.
2. Sweep the source angle over -60 to +60 degrees and report mean absolute
   error and RMSE. Expect error to grow toward the edges, because everything
   depends on `sin(theta)` and sine flattens out near 90 degrees.
3. Sweep SNR from -10 to 30 dB and find where each algorithm breaks.
4. Set `d = lambda` deliberately and photograph the grating lobes. That is the
   cleanest possible justification for choosing 25.9 mm.
5. Two sources, walked closer together, until beamscan merges them and MUSIC
   still separates them.
6. Multipath. Coherent arrivals break MUSIC outright. The fix is spatial
   smoothing, and with only four elements it costs an element. That constraint
   is worth quantifying.

## Course dates

| Item | Due | Weight |
|---|---|---|
| Weekly reports | Every Friday | 20% |
| Final presentation | 7 Dec 2026 | 40% |
| Final report, individual | 11 Dec 2026 | 25% |

---

## Course material and team documents

```
course/          documents provided for the class, credited in course/README.md
proposal/        how we picked this project, and the team proposal as submitted
presentations/   intro deck
reports/         understanding summary and the weekly report template
docs/project-status.md    dates, grading, meeting times, where things stand
docs/rf-quick-reference.md  formulas and precomputed line lengths
```
