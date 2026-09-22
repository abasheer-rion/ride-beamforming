# Sept 22: the array model works

Ran in MATLAB Online. Numbers below are what it actually printed.

Setup was four elements at 5.8 GHz, spacing 25.844 mm, one source at 30 degrees,
200 snapshots, 20 dB SNR, fixed seed. Written straight from the equations, no
toolboxes.

```
lambda = 51.688 mm    d = 25.844 mm
phase step between neighbours at 30 deg = 90.00 deg

true +30.000 | beamscan +30.070 | mvdr +30.060 | music +30.070

steer to +30.07 deg: weight phase step = +90.19 deg
```

The 90 degrees is the number we worked out by hand, so the equation in our notes
is right. All three DOA methods land within 0.07 degrees of the true 30, which
at this SNR with one source is about as good as it gets.

The weights came back out with the same 90 degree step. That is worth saying out
loud because it is the whole idea: the array points at the source by putting back
the same phase pattern the source created on the way in.

Plots came out as expected. Beamscan is a wide bump around 26 degrees across,
MVDR is tighter, MUSIC is a spike. All three peak at 30. On the pattern plot the
unsteered beam sits at 0 and the steered one sits on the source, sidelobes down
around 12 dB.

Figures saved as `ride_doa_spectra_5p8GHz.png` and `ride_beam_steered_5p8GHz.png`
in MATLAB Drive. Copy them into `results/`.

Things to keep in mind before quoting any of this. It was run as a trimmed down
version typed into the command window, so the full script has not been run start
to finish yet, and the toolbox version has not been run at all. One source, no
multipath, ideal elements, perfect calibration, and 20 dB SNR is generous. Every
one of those is optimistic.
