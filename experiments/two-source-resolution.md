# Two-source resolution: the experiment that separates the algorithms

Two equal-power independent sources centred on 30 degrees, walked apart from 5
to 40 degrees. 100 trials per separation, 200 snapshots, 20 dB SNR, four
elements at half-wavelength spacing.

A trial counts as resolved only if the spectrum shows two distinct peaks **and**
both land within one third of the true separation. That is a strict criterion,
deliberately, so a single broad blob does not score as a success.

Numbers in `two-source-resolution.csv`.

## Result

| Algorithm | Reliably resolves down to |
|---|---|
| MUSIC | **5 degrees** |
| MVDR / Capon | **12 degrees** |
| Conventional beamscan | **40 degrees** |

MUSIC is eight times better than conventional beamforming on the same four
elements and the same data.

## Why this matters more than the other two sweeps

The angle sweep and the SNR sweep both showed all three algorithms tied to three
decimal places. It would have been reasonable to conclude that the algorithm
choice is irrelevant and to use the simplest one.

That conclusion would have been wrong, and this sweep is why. Accuracy and
resolution are different things. Locating one source is easy and every method
does it equally well. Separating two is hard, and it is the only place the
mathematics actually differs.

MUSIC beats the array's natural 26 degree beamwidth by a factor of five. That is
not a trick: beamwidth limits how finely a *beam* can discriminate, and MUSIC
does not form a beam. It tests how perpendicular each candidate steering vector
is to the noise subspace, and that test stays sharp well past the point where
two beams would overlap into one bump.

## The honest caveat

Beamscan needing 40 degrees is worse than the 26 degree beamwidth figure would
suggest. That is the strict criterion doing its job. At 30 degrees separation
beamscan resolved 42 percent of trials, so it is already partially working
around the beamwidth, it just is not reliable there. Quote 26 degrees as the
theoretical limit and 40 as the separation at which beamscan works every time.

Also: these two sources are independent. Real multipath produces *coherent*
sources, which breaks MUSIC outright. That is the next experiment, and it is
the one likeliest to overturn this result.
