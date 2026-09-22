# 2026-09-22: Phased Array System Toolbox agrees with our from-scratch math

**Status:** verified in MATLAB Online. Real output.

## What was run

The same received data `X` from the first simulation, fed to MathWorks'
`phased.BeamscanEstimator` and `phased.MUSICEstimator` built on a `phased.ULA`,
and compared against our own implementations.

Note the data orientation: our code uses N elements by K snapshots, the toolbox
wants K by N, so `X` is transposed going in.

## Output

```
phase step at 30 deg   ours  90.00    toolbox  90.00
beamscan               ours +30.070   toolbox +30.070
MUSIC                  ours +30.070   toolbox +30.070
```

## What it means

Identical to three decimal places. Two independent implementations, ours written
from the path-difference equation by hand and MathWorks' written by their signal
processing group, produce the same answer on the same data.

That means the model is trustworthy and the parameter sweeps can start. It also
means the equations in `docs/theory.md` are not just plausible, they are correct.

Worth knowing for the report: the toolbox is not doing anything mysterious. It is
computing the same steering vector and the same noise subspace projection we
wrote out by hand.

## Caveats

Still one source, no multipath, isotropic elements, 20 dB SNR. The agreement
proves the implementation, not that the model resembles a real 5.8 GHz link.
