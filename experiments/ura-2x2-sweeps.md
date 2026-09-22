# Sweeps rerun on the 2x2 grid

Same tests as the linear array, now on the 2x2 URA. 5.8 GHz, 25.844 mm spacing,
MUSIC, search grid 0.5 degrees in both azimuth and elevation. Numbers in
`ura-2x2-sweeps.csv`.

## Angle sweep, elevation held at 20 degrees

```
  az     RMSE az   RMSE el   fails>5deg
 -60      0.24      0.00         0
 -45      0.07      0.00         0
 -30      0.14      0.00         0
 -15      0.00      0.00         0
  +0      0.00      0.00         0
 +15      0.00      0.00         0
 +30      0.10      0.00         0
 +45      0.07      0.00         0
 +60      0.23      0.00         0
```

Read this one carefully. The search grid is half a degree, so any error under a
quarter of a degree comes out as 0.00. The array is hitting the grid floor at
most angles, not beating the linear array. What is still visible is the same
pattern as before, error creeping up toward plus and minus 60 degrees, because
everything still depends on sin of the angle.

The elevation column is the point of the whole exercise. Those numbers exist. On
the linear array there was no elevation estimate to report at all.

## SNR sweep, source at azimuth 30, elevation 20

```
        2x2 URA              4 element ULA
 SNR   RMSE   fails         RMSE   fails
 -10   9.653   73%          4.349    9%
  -5   3.733   15%          1.107    0%
   0   1.717    0%          0.525    0%
  +5   0.915    0%          0.272    0%
 +10   0.570    0%          0.147    0%
 +15   0.316    0%          0.089    0%
 +20   0.112    0%          0.051    0%
```

This is the real cost of moving to a grid, and it is worse than the beamwidth
numbers suggested on their own.

Angle error is about three times larger at every SNR. More importantly the
breakdown threshold shifts up by roughly 5 dB. At -5 dB the linear array never
failed in 300 trials. The 2x2 fails 15 percent of the time. At -10 dB it fails
almost three quarters of the time.

Two reasons. Each axis only has two elements, so the aperture along any one
direction is half what it was. And the search is now two dimensional, which gives
noise many more places to throw up a false peak than a single line of angles did.

## What this means for us

We need about 5 dB more signal than we would have with the linear array to get
the same reliability. That goes straight into the link budget. If the beacon and
the array end up marginal, this is the first thing to blame.

It is also the strongest argument for scaling to 4x4. Sixteen elements puts four
on each axis, which is the aperture the linear array had, in both directions at
once.

## Still to do on the grid

- Two source resolution. With a 60 degree beamwidth this should be much worse
  than the 5 degrees MUSIC managed on the line, and it is worth knowing by how
  much before we promise anything.
- Multipath. Spatial smoothing needs overlapping subarrays and a 2x2 barely has
  any. Forward backward averaging should still work. Worth confirming, because if
  neither works at this size that is a genuine limitation of the proof of concept
  rather than something we can tune away.
- Rerun the angle sweep on a finer grid so the accuracy numbers are not floored.
