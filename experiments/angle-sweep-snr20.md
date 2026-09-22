# Angle sweep at 20 dB

Nine source angles from -60 to +60 in 15 degree steps, 200 noise trials each,
200 snapshots per trial. Four elements, half wavelength spacing, 5.8 GHz.
Numbers are in `angle-sweep-snr20.csv`.

```
RMSE at 0 deg    = 0.040 deg
RMSE at +/-60    = 0.084 deg
ratio            = 2.12x
overall MAE      = 0.045 deg
```

Error is smallest straight ahead and roughly doubles by the time you get out to
60 degrees. That is not noise in the result, it is the geometry. Everything
depends on sin(theta), and near 90 degrees sine barely changes, so a big swing in
angle produces almost no change in the phase we measure. The array is least
sensitive exactly where it is pointed worst. If we ever quote an accuracy figure
it needs the angle attached to it.

The other thing that came out of this is that beamscan, MVDR and MUSIC agree to
three decimal places at every single angle. At 20 dB with one source there is
nothing separating them and choosing MUSIC gains us nothing.

That second point is easy to get wrong, because the instinct is that the more
sophisticated algorithm must be better. It is not, at least not here. MUSIC earns
its place when sources are close together or the SNR is bad, and neither is true
in this test. The sweeps that should actually split them are the SNR sweep and
the two source sweep.

One source, ideal elements, no multipath. 0.045 degrees is a best case and should
not be quoted as system accuracy.
