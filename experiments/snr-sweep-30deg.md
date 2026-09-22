# SNR sweep, source fixed at 30 degrees

SNR from -10 to +30 dB in 5 dB steps, 300 trials each, 200 snapshots per trial.
Counting a trial as a gross failure if the estimate misses by more than 5
degrees, which means the peak went somewhere else entirely rather than just being
a bit noisy. Numbers in `snr-sweep-30deg.csv`.

Error doubles for every 5 dB of SNR we lose. From +30 dB down to -5 dB it goes
0.015, 0.029, 0.051, 0.089, 0.147, 0.272, 0.525, 1.107 degrees. Every step is
almost exactly a factor of two, which is clean enough that we can predict
accuracy anywhere in that range without rerunning anything.

Then it falls off a cliff between -5 and -10 dB. At -5 dB every one of the 900
trials across the three algorithms came in within 5 degrees. At -10 dB, 27 to 31
out of 300 did not, so around 10 percent. This is the classic threshold effect.
Performance holds up and then collapses rather than degrading gently.

What that means practically is that a link budget for this thing needs about -5
dB SNR as a hard floor with margin on top. An average error figure on its own
hides this completely, because a one in ten chance of pointing the beam at a
totally wrong angle does not show up in an RMSE number.

Small surprise at the threshold: MUSIC did slightly worse than beamscan. 31 gross
failures against 27, and RMSE of 4.450 against 4.349 degrees. It is a small gap
but it points the opposite way to the usual assumption. MUSIC needs to cleanly
separate the signal and noise eigenvalues, and at -10 dB that separation is not
reliable, so the extra machinery works against it.

Still a single source, so nothing here gives us a reason to prefer one algorithm
over another above threshold. The two source sweep is the one that should.
