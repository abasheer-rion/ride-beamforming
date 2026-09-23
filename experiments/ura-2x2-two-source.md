# Two sources on the 2x2, and where it gives up

Two equal power independent sources, both at elevation 0, azimuths swept apart
from 10 to 100 degrees. 50 trials each, 20 dB SNR, MUSIC.

```
sep (deg)  resolved
   10        0.00
   20        0.02
   30        0.00
   40        0.00
   50        0.00
   60        0.00
   80        0.00
  100        0.00
```

It never works. Not at 100 degrees apart, which is more than the entire 60 degree
beamwidth and then some. On the four element line MUSIC managed 5 degrees.

## Why

A 2x2 grid has two elements along each axis. Two elements can locate one source
on that axis and no more. Putting both sources at the same elevation means they
differ only in azimuth, so the whole job falls on one axis that only has two
elements to do it with. There is no amount of separation that fixes that.

It is not that MUSIC is short of elements overall. Four elements and two sources
satisfies the usual rule that you need more elements than signals. The problem is
that the four elements are arranged so that no single axis has more than two, and
the sources only differ along one axis.

## When it does work

The multipath test had sources at azimuth 30 elevation 20 and azimuth -20
elevation -10, so they differed on both axes. There it resolved both every single
time, 100 out of 100.

So the rule for the 2x2 is: **two sources can be separated only if they differ in
both azimuth and elevation.** Two sources sharing an elevation are invisible to
each other no matter how far apart they are in azimuth.

## What this means for the project

This is the sharpest limitation we have found and it needs to be in the report
rather than discovered later.

For a single beacon it does not matter at all. Everything we have measured about
locating one source stands. The 2x2 finds it, in both angles, accurately.

It matters as soon as there are two things to distinguish, and multipath is the
common case. A ground reflection usually arrives at a different elevation from
the direct path, so we get lucky there and the geometry works in our favour. A
reflection off a wall at the same height as the direct path would not be
separable.

At 4x4 this goes away. Four elements per axis is enough to separate sources along
a single axis, which is exactly what the linear array demonstrated.

## Caveat

The 0.02 at 20 degrees separation is one trial out of fifty, which is noise, not a
narrow window where it works.

## Update, Sept 23

The rule above is not quite exact. Sources must differ along both **axes of
the grid**, meaning different `sin(el)` and different `cos(el)*sin(az)`. Two
sources can differ in azimuth and elevation and still fail, for example
(20, 0) and (26.5, 40), which share `cos(el)*sin(az)`. When sources do differ
on both axes, MUSIC separates them from 14 degrees apart. Numbers in
`ura-2x2-two-source.csv`, rerun with `matlab/ura_2x2_two_source.m`.
