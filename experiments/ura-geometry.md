# Moving from a linear array to a 2x2 grid

The design is now a uniform rectangular array. 2x2 for the proof of concept,
4x4 later when there is time and budget. Same 5.8 GHz, same half wavelength
spacing of 25.844 mm.

## Why bother

A linear array cannot tell a source above it from one below it. It is
rotationally symmetric about its own axis, so it only ever recovers one angle.
A grid measures phase along two axes and gets azimuth and elevation both.

Checked it works. One source at azimuth 30, elevation 20, 20 dB SNR:

```
2x2 URA: true az 30.0 el 20.0  ->  est az 30.0 el 20.0
```

Exact on a half degree grid. The elevation number is something the linear array
could never have produced.

## What it costs

```
2x2 URA  ( 4 elements): azimuth 3dB beamwidth 60.0 deg, no sidelobes
4x4 URA  (16 elements): azimuth 3dB beamwidth 26.3 deg, first sidelobe -11.30 dB
4 element ULA         : azimuth 3dB beamwidth   26 deg, first sidelobe -11.30 dB
```

The 2x2 has two elements per axis, so its beam is more than twice as wide as the
linear array we started with. Same four elements, spread over two axes instead of
one, so each axis gets half of them.

The 4x4 gets the azimuth resolution back to where the linear array was, and
delivers the same in elevation. That is the argument for scaling up.

## The one thing the 2x2 does better

It has no sidelobes at all. Two elements per axis cannot produce them. The 4x4
and the linear array both leak at 11.3 dB below the main lobe, and sidelobes are
how a signal from completely the wrong direction gets into the array.

So the 2x2 is not simply a worse version. It trades resolution for immunity to
off angle interference. For a proof of concept where we control where the source
is, that is a reasonable trade.

## Status of everything measured so far

Every sweep in this folder was run on the four element linear array. Those
numbers stand as the baseline and the physics behind them does not change, but
they do not describe the 2x2 grid. Needs rerunning on the new geometry:

- angle sweep, now over azimuth and elevation
- SNR sweep
- two source resolution, expected to be much worse given the 60 degree beamwidth
- multipath, where spatial smoothing on a 2x2 is a real problem since there is
  almost nothing left to smooth over
