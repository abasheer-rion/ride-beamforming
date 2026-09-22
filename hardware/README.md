# Hardware

Deferred. The professor asked for software, theory and simulation first, so this
is where the hardware track waits.

## Why the original plan was sound

Four separate receivers are not a phased array. Each has its own oscillator and
its own random phase offset at power-up, so the phase differences the whole
method depends on are meaningless. Purpose-built direction finding receivers
solve this with a single shared clock and dedicated on-board calibration
hardware.

Our original approach sidesteps the problem completely. A Butler matrix forms
fixed beams in passive analogue hardware, and a power detector only measures
**power** on each beam port. No coherent multi-channel receiver, no shared clock,
no phase calibration. For a $100 budget that is the right architecture.

## Approach A: 4x4 Butler matrix

Four antennas, a passive 4x4 Butler matrix, an RF switch to select beam ports, a
power detector, a microcontroller. Each input port produces a beam at a
different fixed angle. Sweep the ports, find the strongest, and that tells you
roughly where the source is.

MathWorks ships a "Switched Beam Array with Butler Matrix" example in Antenna
Toolbox that already simulates this. Reproducing it at 5.8 GHz keeps the
hardware track alive as software while hardware is on hold.

Published 4x4 designs exist at 2.4 GHz and 5.2 GHz on FR-4, which brackets our
5.8 GHz target. The geometry scales.

## Approach B: switched phase lines

Electronically select transmission line delays to produce different steering
angles. More flexible than a Butler matrix but needs more RF switches and more
control hardware.

## Before ordering anything

- Confirm whether PCB fabrication comes out of the $100 budget.
- Cheap and useful early: power detector module, beacon module, SMA connectors.
  Firmware work can start before any board exists.

## Calibration, whenever real measurements happen

The maths assumes ideal steering vectors. Real elements have individual phase
and amplitude offsets from cable lengths, connectors and mutual coupling.
Measure calibration coefficients against a source at a known angle and fold them
into the steering vector before computing weights. Skipping this is the usual
reason a simulation that works perfectly produces nonsense on the bench.
