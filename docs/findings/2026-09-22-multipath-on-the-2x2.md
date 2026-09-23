# Sept 22: multipath on the 2x2, and the one fix that still works

Same test as the linear array, now on the grid. Direct arrival at azimuth 30
elevation 20, reflection at azimuth -20 elevation -10, 0.8 amplitude, 20 dB SNR,
100 trials.

```
independent sources      1.00
coherent reflection      0.00
coherent + fwd-back avg  1.00
```

Worse than the line, where MUSIC still scraped 4 percent. On the grid a coherent
reflection takes it to zero. Not one trial in a hundred found both arrivals.

Forward backward averaging fixes it completely. You build

```
R_fb = ( R + J*conj(R)*J ) / 2
```

where J is the exchange matrix. This works on a 2x2 because the array is
centro symmetric, meaning every element has a mirror twin through the centre.
Element 1 pairs with 4 and element 2 pairs with 3. If the geometry were not
symmetric this would not be available either.

Spatial smoothing is not available at this size and that is worth stating plainly.
It needs overlapping subarrays, and the largest you can cut from a 2x2 is a pair
of elements. Two elements can separate at most one source, so there is nothing to
smooth with. On the four element line we had two subarrays of three and it worked.
On the grid we have nothing.

So for the 2x2 there is exactly one repair for multipath, not two. It happens to
be the cheap one, and it does not cost an element the way spatial smoothing does,
but there is no fallback if it fails. At 4x4 both options come back.

Also worth remembering that beamscan never breaks under multipath, because it
never assumed the sources were independent in the first place. If forward
backward averaging ever lets us down, dropping back to plain beamscan and
accepting the wider beam is a real option rather than a failure.

**Update, Sept 23:** the beamscan fallback does not hold on the 2x2. With these
two arrivals, 57 degrees apart, beamscan misses the second one even when the
sources are independent, because its 60 degree beam is too wide. Numbers in
`experiments/ura-2x2-multipath.csv`, rerun with `matlab/ura_2x2_multipath.m`.
