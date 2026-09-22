# Experiments

Parameter sweeps and the numbers they produced. One folder or file per sweep.

## Planned

| # | Sweep | What we are looking for |
|---|---|---|
| 1 | Source angle, -60 to +60 in 15 degree steps | Mean absolute error and RMSE per algorithm. Error should grow toward the edges because everything depends on sin(theta). |
| 2 | SNR, -10 to 30 dB | Where each algorithm breaks. MUSIC should win at high SNR and fail first at low SNR. |
| 3 | Element count, N = 4, 8, 16 | Beamwidth should roughly halve each time the count doubles. |
| 4 | Spacing, d = lambda/4, lambda/2, lambda | Grating lobes appear at d = lambda. This is the experiment that justifies 25.9 mm. |
| 5 | Two sources, walked closer together | The separation at which beamscan merges them and MUSIC still resolves them. |
| 6 | Multipath, a coherent second arrival | MUSIC should degrade. Then test spatial smoothing and measure what losing an effective element costs. |

## Recording a sweep

Save the raw numbers as CSV next to a short markdown note. Numbers in the CSV,
interpretation in the note. Do not make the reader dig the conclusion out of a
spreadsheet.
