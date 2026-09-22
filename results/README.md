# Results

Exported figures. PNG at 200 dpi or better so they survive being dropped into a
report or slide.

From MATLAB:

```matlab
exportgraphics(figure(1), 'results/doa_spectra.png', 'Resolution', 200);
```

Name files so the parameters are obvious, for example
`doa_spectra_5p8GHz_N4_snr20.png`. Six weeks from now nobody remembers which
plot used which SNR.
