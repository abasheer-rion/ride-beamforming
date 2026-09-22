# Beamforming and direction finding - research notes

Compiled 22 Sept 2026. Sources at the bottom. Written for the 5.8 GHz,
four element, software-first version of the project.

---

## 1. The one constraint that shapes everything: we only have four elements

Almost every limitation below traces back to N = 4.

**Beamwidth.** For a half wavelength ULA the half-power beamwidth is roughly

```
HPBW ~ 1.8 / (N * cos(theta))   radians
```

At N = 4 and broadside that is about 26 degrees. That is the natural width of
our main lobe. Two sources closer together than roughly that will merge into
one bump under conventional beamscan.

**Maximum number of sources.** You need more elements than signals. MUSIC
needs N > D strictly. With four elements we can in principle separate three
sources; in practice, at realistic SNR, one or two.

**Accuracy is not the same as resolution.** A single source can be located far
more precisely than the beamwidth - the peak of a smooth spectrum can be found
to a fraction of a degree at good SNR. The Cramer-Rao bound (the best any
unbiased estimator can do) improves with SNR, with the square of the aperture,
and with more snapshots. So expect: excellent accuracy on one source, poor
ability to separate two.

**Error grows toward endfire.** Everything depends on sin(theta). Near
+/-90 degrees, sin flattens, so a large change in angle produces almost no
change in phase. Angle error at +/-60 deg will be visibly worse than at 0 deg.
Show this in the sweep - it is a real result, not a bug.

---

## 2. Why lambda/2, stated properly

Element spacing is spatial sampling, and the Nyquist criterion applies in
space exactly as it does in time:

```
d <= lambda/2
```

Go above lambda/2 and grating lobes appear: extra full-height lobes at wrong
angles, and the array genuinely cannot tell which one is the real source.
Go well below lambda/2 and there are no grating lobes, but the aperture
shrinks, the main lobe widens, and resolution gets worse. Below about
lambda/4 it degrades badly.

lambda/2 is the largest unambiguous spacing over the full -90..+90 field of
view. At 5.8 GHz that is **25.9 mm**.

**Experiment to run:** set d = lambda and re-plot the pattern. The second lobe
appearing is the cleanest possible justification for our spacing choice, and
it is one figure.

---

## 3. The four algorithms, and when each one breaks

| Algorithm | Idea | Strength | Breaks when |
|---|---|---|---|
| Conventional beamscan (Bartlett) | Point at every angle, measure power | Always stable, no tuning, no prior knowledge | Cannot resolve sources closer than the beamwidth |
| MVDR / Capon | Unit gain at theta, minimise everything else | Nulls interferers, much sharper peak | Needs to invert the covariance matrix; sensitive to element position error and calibration error |
| MUSIC | Noise subspace is perpendicular to true steering vectors | Far sharper than beamwidth; best resolution | Must know the number of sources; fails on coherent sources |
| ESPRIT / root-MUSIC | Closed-form, no scanning | Fast, no grid search, no spectrum to peak-pick | Same coherent-source problem; ESPRIT gives no spectrum to plot |

Weight equations worth memorising:

```
conventional:  w = a(theta)                       (just the steering vector)
MVDR:          w = R^-1 a / (a^H R^-1 a)
```

---

## 4. The trap that will cost us a week if we do not know it

**Multipath makes signals coherent, and coherent signals break MUSIC.**

A reflection is a delayed copy of the same source. Two coherent arrivals make
the spatial covariance matrix rank deficient, the signal subspace collapses,
and every subspace method (MUSIC, root-MUSIC, ESPRIT) fails - not gracefully,
it just returns wrong angles.

The standard fixes:

- **Forward backward averaging** - in the toolbox, set
  `ForwardBackwardAveraging = true`. Cheap, handles one coherent pair.
- **Spatial smoothing** - set the `SpatialSmoothing` property. Each increment
  handles one more coherent source **but costs one effective element**.

That second clause matters enormously for us. With four elements, one step of
spatial smoothing leaves an effective three-element array: wider beam, worse
resolution. This is a concrete reason to consider more elements if the budget
ever allows, and it is a good final-report finding either way.

---

## 5. MATLAB conventions that produce confidently wrong answers

- **A ULA lies along the y-axis by default** (`ArrayAxis` property). Broadside
  is the x-axis.
- **ULA DOA estimators return BROADSIDE angles, not azimuth.** A ULA is
  rotationally symmetric about its own axis, so azimuth and elevation cannot
  both be recovered. At elevation = 0 the broadside angle equals azimuth,
  which is why our scripts work - but the two are not the same quantity in
  general, and the documentation is explicit about it.
- **Data orientation flips between our code and the toolbox.** Hand-written
  array maths uses N elements x K snapshots. Toolbox system objects want
  K snapshots x N elements. Transposing this wrongly is the classic first bug.
- The sign convention in the steering vector exponent is arbitrary. Pick one
  and use it for both DOA and beamforming, or the beam will steer to the
  mirror angle.

`sensorsig(pos, Nsamp, angs, nPower)` is a shortcut for generating array data,
with `pos = getElementPosition(ula)/lambda`. Simpler than `collectPlaneWave`
for pure simulation work.

---

## 6. What comparable projects did, and what went wrong for them

**Phase coherence is the single hardest hardware problem.** Four separate
receivers are not a phased array. Each has its own oscillator and its own
random phase offset at startup, so the phase differences we depend on are
meaningless. This is precisely why the KrakenSDR - a purpose built five-channel
direction-finding receiver - drives all five tuners from one clock and carries
dedicated on-board calibration hardware. Its predecessor required physically
disconnecting antennas to calibrate.

Practical consequence for us: **our original Butler-matrix plus power-detector
approach sidesteps this entirely.** A Butler matrix forms fixed beams in
passive analogue hardware and we only measure POWER on each beam port. No
coherent multi channel receiver, no shared clock, no phase calibration. For a
$100 budget that is the right architecture, and now we can say why.

Directly relevant existing work:

- **MathWorks ships a "Switched Beam Array with Butler Matrix" example** in
  Antenna Toolbox - couplers, crossovers, phase shifters, and a staircase
  generator that switches input ports so the main beam hops between angles.
  This is Approach A from our proposal, already simulated. Strong candidate
  for a second MATLAB deliverable that keeps the hardware track alive in
  software.
- **FAU senior design, Spring 2024**: phased antenna array beamforming using
  SDRs. Same project shape, same level.
- **ADALM-Pluto beamformer projects** (jonkraft/Pluto_Beamformer and others):
  low-cost digital beamforming, Python. Useful if we ever get SDRs.
- **PySDR chapter 19** is the best free written treatment of beamforming and
  DOA anywhere. Python, but the equations are identical to ours.
- **morriswmz/doa-tools** (GitHub): MATLAB DOA estimators - MVDR, MUSIC,
  root-MUSIC, ESPRIT - that do not need the Phased Array toolbox. Useful for
  cross checking our from-scratch implementations.

Published 4x4 Butler matrix designs exist at 2.4 GHz and 5.2 GHz on FR-4,
which brackets our 5.8 GHz target - the geometry scales.

---

## 7. Calibration, if we ever take real measurements

The maths assumes ideal steering vectors. Real elements have individual phase
and amplitude offsets from cable lengths, connectors, and mutual coupling.
Measure calibration coefficients against a source at a known angle and fold
them into the steering vector before computing weights. Skipping this is the
usual reason a simulation that works perfectly produces garbage on the bench.

Also worth knowing: the covariance estimate `R = X X^H / K` converges slowly at
low SNR. With few snapshots, adaptive beamformers misbehave. Plotting the
eigenvalues of R shows whether the signal and noise subspaces are actually
separated - a cheap sanity check before trusting any MUSIC result.

---

## 8. Tooling

**MathWorks ships an official MATLAB MCP Server that works with Claude Code.**
Single Go binary, needs MATLAB R2021a or later on PATH. Registered with:

```
claude mcp add --transport stdio matlab -- /full/path/to/matlab-mcp-server
```

It exposes: `detect_matlab_toolboxes`, `check_matlab_code`,
`evaluate_matlab_code`, `run_matlab_file`, `run_matlab_test_file`.

This means MATLAB code can be run and verified directly rather than written
blind. Repo: https://github.com/matlab/matlab-mcp-server

Also available and already on our licence:

- **MATLAB Online** (matlab.mathworks.com) - full MATLAB in the browser, no
  install, same campus licence. Good fallback and good for the teammates.
- **MATLAB Copilot** - appeared on the UTD licence alongside MATLAB.
- **Sensor Array Analyzer app** - interactive array setup and pattern
  visualisation. Fastest way to sanity-check geometry without writing code.
- **MATLAB Engine API for Python** - if we ever want Python driving MATLAB.

---

## Sources

- Direction of Arrival Estimation with Beamscan, MVDR, and MUSIC - https://www.mathworks.com/help/phased/ug/direction-of-arrival-estimation-with-beamscan-mvdr-and-music.html
- High Resolution Direction of Arrival Estimation - https://www.mathworks.com/help/phased/ug/high-resolution-direction-of-arrival-estimation.html
- phased.MUSICEstimator - https://www.mathworks.com/help/phased/ref/phased.musicestimator-system-object.html
- phased.RootMUSICEstimator (forward backward averaging, spatial smoothing) - https://www.mathworks.com/help/phased/ref/phased.rootmusicestimator-system-object.html
- Switched Beam Array with Butler Matrix - https://www.mathworks.com/help/antenna/ug/switched beam-array-with-butler-matrix.html
- patchMicrostrip - https://www.mathworks.com/help/antenna/ref/patchmicrostrip.html
- MATLAB MCP Server - https://github.com/matlab/matlab-mcp-server and https://www.mathworks.com/products/matlab-mcp-server.html
- PySDR chapter 19, Beamforming and DOA - https://pysdr.org/content/doa.html
- KrakenSDR, coherent multi channel direction finding - https://www.krakenrf.com/about-krakensdr
- morriswmz/doa-tools - https://github.com/morriswmz/doa-tools
- FAU senior design, phased antenna array beamforming - https://www.fau.edu/engineering/senior-design/projects/spring2024/phased-antenna-array-beanforming/
- Steer Beams to Reality, MathWorks Student Lounge - https://blogs.mathworks.com/student-lounge/2023/05/22/steer-beams-to-reality-from-phased-array-to-beamforming/
