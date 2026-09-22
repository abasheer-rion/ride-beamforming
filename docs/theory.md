# The theory, derived

Everything in this project comes from one idea: antennas at different positions
are at different distances from a distant source, so the same wave arrives at
each one at a slightly different time, and therefore a slightly different phase.
Measure those phase differences and you can work out where the source is. Impose
them deliberately and you can point the array wherever you like.

Sections 1 to 7 work it through for a line of four elements, because the algebra
is easier to follow in one dimension. Section 9 extends it to the 2x2 grid we are
actually building. Nothing changes conceptually, the phase just runs along two
axes instead of one.

---

## 1. Wavelength and spacing

```
lambda = c / f
```

At f = 5.8 GHz and c = 299,792,458 m/s:

```
lambda = 51.688 mm
d      = lambda / 2 = 25.844 mm
```

Using c = 3e8 gives 51.72 mm instead. The 0.07 percent difference does not
matter for anything here, but be consistent.

## 2. Path difference and phase difference

Put the elements in a line and consider a plane wave arriving at angle theta,
measured from broadside, which is the direction perpendicular to the array.

The wave reaches an element at position `p_n` after travelling an extra distance

```
dL_n = p_n * sin(theta)
```

Distance converts to phase by multiplying by the wavenumber `2*pi/lambda`:

```
dphi_n = (2*pi/lambda) * p_n * sin(theta)
```

For evenly spaced elements, `p_n` steps by `d` each time, so the phase steps by
a constant amount between neighbours:

```
dphi = (2*pi*d/lambda) * sin(theta)
```

This is a **progressive phase shift**: element 2 leads element 1 by the same
amount that element 3 leads element 2, and so on.

### Why lambda/2 makes the numbers clean

Substitute `d = lambda/2`:

```
dphi = pi * sin(theta)
```

At theta = 30 degrees, sin(30) = 0.5, so

```
dphi = pi/2 = 90 degrees
```

Confirmed in simulation to two decimal places. See
[`../docs/findings/2026-09-22-first-simulation.md`](findings/2026-09-22-first-simulation.md).

### Why lambda/2 and not more

`dphi` has to stay inside plus or minus 180 degrees across the whole range of
angles you care about, otherwise two different directions produce the same
measured phase and the array genuinely cannot tell them apart. At the extreme,
theta = 90 degrees, sin(theta) = 1, so

```
dphi_max = 2*pi*d/lambda
```

Setting that equal to pi gives `d = lambda/2`. Any larger and the ambiguity
appears, which shows up in the beam pattern as extra full-height **grating
lobes** at wrong angles.

This is the Nyquist criterion, applied in space instead of time. Element
spacing is spatial sampling.

Going much below lambda/2 is also bad: no grating lobes, but the array is
physically smaller, the main lobe is wider, and angular resolution gets worse.

## 3. The steering vector

Collect the per-element phases into one complex column vector:

```
a(theta) = exp( 1j * (2*pi/lambda) * p * sin(theta) )
```

`a(theta)` is the array's fingerprint for a source at theta. Every algorithm
below is some way of comparing measured data against this vector.

The sign of the exponent is a convention. Either works. What matters is that
direction finding and beamforming use the same one, or the beam will steer to
the mirror angle.

## 4. The measured data

With one source `s(t)` at angle theta and noise `n(t)`:

```
x(t) = a(theta) * s(t) + n(t)
```

`x(t)` is a column of four complex numbers, one per element, per snapshot.
Collect K snapshots into a 4-by-K matrix `X`.

Every algorithm works from the **sample covariance matrix**:

```
R = X * X' / K
```

R is 4-by-4 and holds the average correlation between every pair of elements.
That is where the direction information actually lives.

## 5. Direction finding

### Conventional beamscan (Bartlett)

Point the array at every candidate angle and measure the power that comes back.

```
P(theta) = a(theta)' * R * a(theta) / (a' * a)
```

Always stable, nothing to tune, no prior knowledge needed. Limitation: the peak
is as wide as the array's natural beam, so two sources closer than the beamwidth
merge into one bump. With four elements that width is about 26 degrees.

### MVDR / Capon

Instead of just pointing at theta, find the weights that hold unit gain at theta
while minimising total output power. Anything not at theta gets suppressed.

```
P(theta) = 1 / ( a(theta)' * inv(R) * a(theta) )
w        = inv(R) * a / ( a' * inv(R) * a )
```

Sharper peaks and it nulls interferers without being told where they are.
Costs a matrix inversion and is sensitive to element position and calibration
error. Add a small multiple of the identity to R before inverting, called
diagonal loading, to keep it stable with few snapshots.

### MUSIC

With L sources and N elements, the L largest eigenvalues of R belong to the
signals. The remaining N - L eigenvectors span the **noise subspace**, which is
mathematically perpendicular to every true steering vector.

So scan theta and measure how perpendicular `a(theta)` is to that subspace. At
the true angle the projection collapses toward zero and the reciprocal spikes.

```
R = V * D * V'                 eigendecomposition, eigenvalues sorted descending
En = V(:, L+1 : end)           the noise subspace
P(theta) = 1 / || En' * a(theta) ||^2
```

Resolution far beyond the beamwidth. Two costs: you must know L, the number of
sources, and it fails outright on coherent sources.

### Why multipath breaks MUSIC

A reflection is a delayed copy of the same signal, not an independent one. Two
coherent arrivals make R rank deficient, the signal subspace collapses, and the
method returns wrong angles rather than failing loudly.

Fixes: **forward backward averaging**, cheap, handles one coherent pair; and
**spatial smoothing**, which handles more but costs one effective element per
step. With only four elements that is expensive, and quantifying exactly how
expensive is a real result for this project.

## 6. Beamforming

To listen in direction theta0, weight each element by the conjugate of the phase
that direction would produce, so all four line up and add:

```
w = a(theta0) / N
```

The array response to a source at any angle theta is then

```
G(theta) = w' * a(theta)
```

which peaks at theta0 by construction. `w = ones/N` gives the unsteered case,
beam at broadside.

This is the same steering vector as before, used in the other direction. Direction
finding reads the phases off the incoming wave; beamforming writes them back in.

## 7. What four elements costs you

**Beamwidth.** For a half wavelength ULA:

```
HPBW ~ 1.8 / (N * cos(theta))   radians
```

At N = 4 and broadside, about 26 degrees. Two sources closer than that merge
under conventional beamscan.

**Maximum sources.** You need more elements than signals. MUSIC needs N > L
strictly. Four elements means three sources in theory, one or two in practice.

**Accuracy is not resolution.** A single source can be located to a fraction of
a degree at good SNR, far finer than the beamwidth. What four elements limits is
the ability to *separate* two sources, not to *locate* one.

**Error grows toward endfire.** Everything depends on sin(theta). Near plus or
minus 90 degrees, sine flattens, so a large change in angle barely changes the
phase. Angle error at 60 degrees will be visibly worse than at 0. That is
physics, not a bug, and the sweep should show it.

## 8. MATLAB conventions that produce confidently wrong answers

- A `phased.ULA` lies along the **y-axis** by default. Broadside is the x-axis.
- ULA DOA estimators return **broadside angles, not azimuth**. A ULA is
  rotationally symmetric about its own axis, so azimuth and elevation cannot
  both be recovered. At elevation zero the two are equal, which is why the code
  here works, but they are different quantities.
- Data orientation flips. Hand-written array maths uses N elements by K
  snapshots. Toolbox system objects want K snapshots by N elements. Getting
  this backwards is the classic first bug.

## 9. Going from a line to a grid

A line of elements only ever recovers one angle. Rotate a source around the axis
of the array and every element sees exactly the same phase, so the array cannot
tell a source above it from one below it. That is why we moved to a grid.

Put elements at positions `(y_m, z_n)` in a plane, with broadside along x. A
source at azimuth `az` and elevation `el` arrives along the unit vector

```
u = [ cos(el)*cos(az) ; cos(el)*sin(az) ; sin(el) ]
```

Only the components lying in the plane of the array matter, so the phase at
element `(m,n)` is

```
dphi_mn = (2*pi/lambda) * ( y_m*cos(el)*sin(az) + z_n*sin(el) )
```

Compare that to the one dimensional case. It is the same expression twice, once
per axis, added together. The steering vector is still a column of complex
numbers, one per element, it just depends on two angles now instead of one.
Beamscan, MVDR and MUSIC all carry over unchanged, because none of them care what
shape the array is, only what the steering vector looks like.

### What the 2x2 costs

Four elements in a line put all four along one axis. A 2x2 grid puts two on each.
Resolution along an axis depends on how far apart the outermost elements on that
axis are, so halving the count per axis roughly doubles the beamwidth.

```
2x2 URA  ( 4 elements): azimuth 3dB beamwidth 60.0 deg, no sidelobes
4x4 URA  (16 elements): azimuth 3dB beamwidth 26.3 deg, first sidelobe -11.30 dB
4 element ULA         : azimuth 3dB beamwidth   26 deg, first sidelobe -11.30 dB
```

So the 2x2 buys elevation and pays for it with about half the azimuth resolution.
A 4x4 gets that resolution back and gives the same in elevation, which is the
reason to scale up.

The 2x2 does have one property neither of the others has. With two elements per
axis there are no sidelobes at all, only the main lobe and nulls. Sidelobes are
how a signal from completely the wrong direction gets into the array, so at this
size we are immune to that in exchange for the wider beam.
