# RF Direction Finder and Beam Steering at 5.8 GHz

UT Dallas RIDE, Fall 2026. Ayan Basheer, Dhruv Patel, Mamadou Balde.

This repo is where we keep everything for the project. Code, derivations, test
results, plots, course documents, weekly reports. If it is part of the project it
goes in here so nothing gets lost and the final report writes itself.

The project is a four element antenna array that figures out which direction a
5.8 GHz signal is coming from, then steers its beam that way. Software and theory
first. Hardware later.

## What works so far

| Piece | State |
|---|---|
| 5.8 GHz four element ULA model | Working, verified |
| DOA estimation: beamscan, MVDR, MUSIC | Working, all three within 0.07 deg |
| Beam steering | Working, main lobe lands on the source |
| Phased Array Toolbox cross check | Agrees with our own code to 3 decimals |
| Angle sweep | Done. Error doubles from broadside to 60 deg |
| SNR sweep | Done. Array breaks between -5 and -10 dB |
| Two source resolution | Done. MUSIC 5 deg, MVDR 12 deg, beamscan 40 deg |
| Multipath and coherent sources | Not started |
| Hardware | Parked. See `hardware/` |

## First result

Four elements, half wavelength spacing, one source at 30 degrees, 20 dB SNR.

```
lambda = 51.688 mm    d = 25.844 mm
phase step between neighbours at 30 deg = 90.00 deg

true +30.000 | beamscan +30.070 | mvdr +30.060 | music +30.070

steer to +30.07 deg: weight phase step = +90.19 deg
```

The 90 degrees matches what we worked out by hand. The steering weights come back
out at the same 90 degrees, which is the point of the whole thing. The phase the
incoming wave puts on the array is the phase you feed back in to point at it.

## Numbers we are using

| Quantity | Value | Why |
|---|---|---|
| Carrier | 5.8 GHz | Decided September 2026. Anything saying 2.4 or 2.45 GHz is old. |
| Wavelength | 51.7 mm | lambda = c / f |
| Spacing | 25.9 mm | Half a wavelength. Any wider and you get grating lobes. |
| Elements | 4 | What we have. Gives a beamwidth of about 26 degrees. |

The 61 mm spacing in our old slides was for 2.45 GHz. Do not use it.

## The short version of the theory

A wave coming in at angle theta hits element n at position p_n after travelling
an extra `p_n * sin(theta)`, so it picks up an extra phase of

```
dphi_n = (2*pi/lambda) * p_n * sin(theta)
```

Stack those into a vector and you have the steering vector, which everything else
is built on:

```
a(theta) = exp( 1j * (2*pi/lambda) * p * sin(theta) )
```

At half wavelength spacing that simplifies to `pi * sin(theta)` between
neighbours, which is 90 degrees at 30 degrees off broadside.

Direction finding is asking which `a(theta)` best explains what we measured.
Beamforming is the same thing backwards. Weight each element by the opposite
phase so all four line up and add.

Full working: [`docs/theory.md`](docs/theory.md)

## Where things live

```
matlab/          simulation code
docs/            theory, research notes, findings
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

## Keeping records

Every finding gets a file in `docs/findings/` named `YYYY-MM-DD-title.md`. Say
what you changed, what number came out, what it means. Write down the things that
did not work too. Those are usually more useful later than the things that did.

Sweep numbers go in `experiments/` as CSV with a short note beside them. Plots go
in `results/`. Weekly reports go in `reports/`.

## What is next

1. Multipath. A reflection is a copy of the same signal, which should break
   MUSIC. Then try spatial smoothing and see what losing an element costs us.
2. Set the spacing to a full wavelength on purpose so the grating lobes show up.
   That plot is the argument for 25.9 mm.
3. Swap the ideal elements for a real patch antenna in Antenna Toolbox.
4. Rebuild the Butler matrix example at 5.8 GHz to keep the hardware side moving.

## Dates

| Item | Due | Weight |
|---|---|---|
| Weekly reports | Every Friday | 20% |
| Final presentation | 7 Dec 2026 | 40% |
| Final report, individual | 11 Dec 2026 | 25% |
