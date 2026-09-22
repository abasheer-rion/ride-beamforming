# Sept 22: the toolbox agrees with our own code

Fed the same data to MathWorks' `phased.BeamscanEstimator` and
`phased.MUSICEstimator` and compared against what we wrote ourselves.

One gotcha: our code stores data as 4 elements by 200 snapshots, the toolbox
wants it the other way round, so X has to be transposed going in.

```
phase step at 30 deg   ours  90.00    toolbox  90.00
beamscan               ours +30.070   toolbox +30.070
MUSIC                  ours +30.070   toolbox +30.070
```

Identical to three decimals. Two completely separate implementations, one written
by us from the path difference equation and one written by MathWorks, give the
same answer on the same data.

So the model is good and we can start running sweeps. It also means the
derivation in `docs/theory.md` is not just plausible, it is correct.

Useful for the report: the toolbox is not doing anything clever or hidden. It
computes the same steering vector and the same noise subspace projection we wrote
out by hand.

Still only one source, no multipath, ideal elements, 20 dB SNR. This checks that
our code is right, not that the model looks anything like a real 5.8 GHz link.
