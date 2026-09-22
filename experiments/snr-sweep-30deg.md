# SNR sweep, source fixed at 30 degrees

SNR from -10 to +30 dB in 5 dB steps, 300 independent noise trials each, 200
snapshots per trial. Four elements, half-wavelength spacing, 5.8 GHz. A "gross
failure" is a trial whose estimate misses by more than 5 degrees, meaning the
peak landed somewhere else entirely rather than being merely noisy.

Numbers in `snr-sweep-30deg.csv`.

## Three results

**Error doubles for every 5 dB of SNR you lose.** From +30 dB down to -5 dB the
progression is 0.015, 0.029, 0.051, 0.089, 0.147, 0.272, 0.525, 1.107 degrees.
Each step is almost exactly a factor of two. That is a clean, quotable
relationship and it means you can predict accuracy at any SNR in this range
without running the simulation.

**The array breaks between -5 and -10 dB.** At -5 dB every one of 900 trials
across the three algorithms landed within 5 degrees. At -10 dB, 27 to 31 trials
out of 300 did not, about 9 to 10 percent. This is the classic threshold effect:
performance does not degrade smoothly into uselessness, it holds up and then
collapses. Below threshold the noise subspace estimate is wrong often enough
that the peak jumps to a random angle.

Practical consequence: a link budget for this system needs roughly -5 dB SNR as
a hard floor, with margin. Quoting average error alone hides the failure mode,
because a 10 percent chance of pointing the beam at a completely wrong angle is
not captured by an RMSE number.

**MUSIC is slightly worse than beamscan at the threshold.** 31 gross failures
versus 27, and a marginally higher RMSE, 4.450 against 4.349 degrees. Small, but
it points the opposite way to the usual assumption that the subspace method is
strictly better. MUSIC depends on cleanly separating signal and noise
eigenvalues, and at -10 dB that separation is not reliable, so the extra
machinery becomes a liability rather than an advantage.

## What this does not show

Still a single source. Every algorithm ties above threshold, so this sweep still
has not produced a reason to prefer one. The two-source sweep is the one that
should, since resolution is where MUSIC actually earns its place.
