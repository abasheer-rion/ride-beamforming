# Dhruv's notes, Sept 22

Typed up from his handwritten pages so they are searchable. Scan of the original
is next to this file. Everything here is his work.

## Beamforming

Beamforming comes from wave interference. Several antennas transmit and the
electromagnetic waves combine.

Array factor for a ULA, which is the total radiation pattern:

```
AF(theta) = sum over n=1..N of  w_n * exp( j*(n-1)*k*d*sin(theta) )
```

This comes from superposition, which is just what happens when waves interact:

```
E_total = E1 + E2 + E3 + ... + EN = sum of E_n
```

theta is measured from broadside, perpendicular to the array.

Position of element n is `x_n = (n-1)*d`, so the extra distance the wave travels
to reach it is `(n-1)*d*sin(theta)`. Distance becomes phase using `k = 2*pi/lambda`:

```
phase shift = k*(n-1)*d*sin(theta)
```

Spacing is usually `d = lambda/2` to stop unwanted duplicate beams, the grating
lobes. Wavelength is `lambda = c/f`.

`w_n` is the complex weight, the amplitude and phase put on each element. It is
set by where you want to point, theta_0:

```
w_n = amplitude_n * exp( -j*(n-1)*k*d*sin(theta_0) )
w_n = (1/N) * exp( -j*(n-1)*k*d*sin(theta_0) )
```

## Radiation patterns

A radiation pattern is a picture of how the antenna spreads out energy. Plot it
and there are a few things to look for.

- **Main lobe**: the primary beam, where the energy is concentrated. This is what
  you aim at the target.
- **Side lobes**: smaller unwanted peaks pointing other directions.
- **Nulls**: where the waves cancel completely and nothing radiates.

You want side lobes small so energy is not wasted. They are a consequence of the
Fourier transform and cannot be removed entirely.

With uniform weighting, every element fed equally at `w_n = 1/N`, the first side
lobe sits about 13 dB below the main lobe. That leaves the array open to picking
up interference.

To push side lobes down you use amplitude tapering. Feed the middle elements more
power and the outer ones less. Hamming, Chebyshev and Taylor are the usual
tapering windows. The cost is that the main lobe gets wider and peak gain drops.

## Array types

**ULA, uniform linear array.** Elements along one axis, evenly spaced. Controls
phase in one direction only, so it is suited to tracking in the horizontal plane.

**URA, uniform rectangular array.** A two dimensional grid. Phase shifts applied
independently across x and y.

**UCA, uniform circular array.** Elements spread evenly around a centre point, so
the phase weights can rotate all the way around.

| Array | Coverage | Complexity | Used for |
|---|---|---|---|
| ULA | 1D, azimuth | Low | Linear tracking |
| URA | 2D, elevation and azimuth | High | Advanced radar |
| UCA | 360 degrees azimuth | Moderate | Omnidirectional tracking |

Array factor for a URA:

```
AF(theta,phi) = sum over m, n of  w_mn * exp( j*k*( x_m*sin(theta)*cos(phi) + y_n*sin(theta)*sin(phi) ) )
```

where phi is azimuth and theta is elevation, and `w_mn = w_mx * w_ny`.

## Notes on the above

His array factor and our steering vector are the same equation. He indexes
elements from one end, `x_n = (n-1)*d`, and we measure from the centre of the
array. Same physics, the phases just differ by a constant offset that cancels out
of every result.

His weight expression `w_n = (1/N) * exp(-j(n-1) k d sin(theta_0))` is the
conjugate of the steering vector at theta_0, which is exactly what we used to
steer the beam onto the source.

Two things in here we had not covered and should:

**Tapering.** We have only ever used uniform weights. Feeding the middle elements
harder pushes side lobes down at the cost of a wider main lobe. That is a direct
tradeoff against angular accuracy and it is worth measuring rather than guessing.

**URA and UCA.** We are locked into a ULA by the four element budget, but a ULA
cannot tell a source above the array from one below it. Saying so explicitly, and
saying that a URA or UCA would fix it, is a good limitations paragraph for the
report.

One correction. The 13 dB side lobe figure is right for a large array but not for
a small one. Checked in MATLAB:

```
N =  4  first side lobe  -11.30 dB
N =  8  first side lobe  -12.80 dB
N = 16  first side lobe  -13.15 dB
```

At our four elements it is 11.3 dB, not 13. So we leak about 1.7 dB more into the
side lobes than the textbook number suggests. That lines up with the roughly 12 dB
we measured off the beam pattern plot. Small, but it matters, because side lobes
are how a signal from the wrong direction gets into the array in the first place.

Minor typo in the original: the arrays page has ULA written as "uniform
rectangular array". It is uniform linear array.
