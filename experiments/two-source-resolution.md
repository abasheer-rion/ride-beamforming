# Two sources, walked apart

Two equal power independent sources centred on 30 degrees, separation swept from
5 to 40 degrees. 100 trials each, 200 snapshots, 20 dB SNR, four elements at half
wavelength spacing. Numbers in `two-source-resolution.csv`.

A trial only counts as resolved if the spectrum shows two separate peaks and both
land within a third of the true separation. That is strict on purpose so a single
fat blob does not get scored as a success.

| Algorithm | Resolves reliably down to |
|---|---|
| MUSIC | 5 degrees |
| MVDR | 12 degrees |
| Beamscan | 40 degrees |

MUSIC is eight times better than plain beamforming on the same four elements and
the same data.

This is the sweep that matters. The angle sweep and the SNR sweep both had all
three algorithms tied to three decimals, and from those alone you would have
concluded the algorithm does not matter and just used the simplest one. That
conclusion is wrong and this is why.

Accuracy and resolution are two different problems. Finding one source is easy
and every method does it equally well. Telling two apart is hard, and it is the
only place where the maths actually differs.

MUSIC beats the array's natural 26 degree beamwidth by a factor of five, which is
not a trick. Beamwidth limits how finely a beam can discriminate, and MUSIC does
not form a beam at all. It checks how perpendicular each candidate steering
vector is to the noise subspace, and that check stays sharp long after two beams
would have merged into one lump.

Worth being honest about beamscan needing 40 degrees, which is worse than the 26
degree beamwidth figure suggests. That is the strict criterion doing its job. At
30 degrees separation beamscan resolved 42 percent of trials, so it is already
partly working, just not reliably. Quote 26 degrees as the theoretical limit and
40 as where beamscan works every time.

These two sources are independent. Real multipath gives coherent sources, which
should break MUSIC completely. That is the next test and it is the one most
likely to overturn this.
