# Angle sweep, SNR 20 dB

Nine source angles from -60 to +60 degrees in 15 degree steps, 200 independent
noise trials each, 200 snapshots per trial. Four elements, half-wavelength
spacing, 5.8 GHz. Numbers in `angle-sweep-snr20.csv`.

## Result

```
RMSE at 0 deg    = 0.040 deg
RMSE at +/-60    = 0.084 deg
ratio            = 2.12x
overall MAE      = 0.045 deg
```

## Two things this shows

**Accuracy degrades toward endfire, and the factor is about 2.** Error is
smallest at broadside and roughly doubles by 60 degrees. This is not a bug and
not noise. Everything in the array depends on `sin(theta)`, and near plus or
minus 90 degrees sine flattens out, so a large change in angle produces almost
no change in measured phase. The array is least sensitive exactly where the
geometry is worst. Any specification we write should quote accuracy with the
angle it applies at.

**All three algorithms are identical here.** Beamscan, MVDR and MUSIC agree to
three decimal places at every angle. At 20 dB with a single source there is
nothing to choose between them, and picking MUSIC buys you nothing.

That second point is worth stating plainly because it is easy to assume the
fancier algorithm is always better. It is not. MUSIC earns its keep when sources
are close together or when SNR is low, and neither condition is present here.
The sweeps that will actually separate the three are the SNR sweep and the
two-source sweep.

## Caveats

Single source. Isotropic elements. No multipath. The 0.045 degree overall MAE is
a best case and should not be quoted as system accuracy.
