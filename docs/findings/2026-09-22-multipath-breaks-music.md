# Sept 22: multipath breaks MUSIC, and the simplest method is the only one immune

Two sources, one at 30 degrees and one at -20 degrees, 20 dB SNR, 200 trials.
Ran it twice. First with two independent signals, then with the second source as
a coherent reflection of the first, which is what multipath actually is: the same
signal arriving again, scaled and phase shifted.

```
                       beamscan  MVDR   MUSIC
independent sources      1.00    1.00   1.00
coherent (multipath)     1.00    0.55   0.04

MUSIC + fwd-back avg     1.00
MUSIC + spatial smooth   1.00
```

MUSIC goes from finding both sources every time to finding them 4 times in 100.
MVDR drops to about half. Beamscan does not care at all.

That last part is the interesting bit. The crudest method is the only one that
survives, because it never assumed anything about the sources being independent.
MUSIC and MVDR both lean on the covariance matrix having full rank, and a
coherent copy of the same signal makes it rank deficient. Beamscan just sweeps a
beam around and measures power, so there is nothing to break.

Both standard repairs bring MUSIC back to 100 percent. Forward backward averaging
is basically free, you build `(R + J*conj(R)*J)/2` where J is the exchange matrix.
Spatial smoothing splits the array into overlapping subarrays and averages their
covariance matrices, which on four elements means two subarrays of three.

The catch with spatial smoothing is that it costs an element. We go from four
elements to an effective three, so the beam gets wider and resolution drops. On a
large array nobody cares. On four elements it is a real price. Forward backward
averaging does not cost an element, so try that first.

Worth writing into the report: the ranking of these algorithms flips completely
depending on which test you run. On a single source they tie. On two independent
sources MUSIC wins by 8x. On multipath MUSIC loses to the simplest method
available. There is no single best one.

Setup was a reflection at 0.8 amplitude with an arbitrary phase offset, sources
50 degrees apart, which is wide enough that beamscan can handle it. Closer
together and beamscan would fail too, so 1.00 for beamscan is not a claim that it
is robust in general.
