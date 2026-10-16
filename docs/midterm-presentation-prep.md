# Midterm presentation prep: RF direction finding and beam steering

## The project in one sentence

Use four antennas to estimate where a 5.8 GHz signal is coming from, then change the relative phase at the antennas so the array listens more strongly in that direction.

## What to say about the design

- **Simulation array:** a 2 by 2 uniform rectangular array (URA), four ideal elements in a square. At 5.8 GHz the free-space wavelength is 51.69 mm, so half-wavelength spacing is 25.84 mm.
- **Why a grid:** a four-element line measures direction along one axis. A 2 by 2 grid measures phase along two axes, so one source's azimuth (left/right) and elevation (up/down) can both be estimated.
- **Antenna type:** the current MATLAB results use ideal point/isotropic elements. They do not yet prove a particular physical antenna. The proposal/build notes discuss printed patch antennas, but antenna design and hardware are still parked. Say “four 5.8 GHz patch antennas are a candidate for the prototype” only if the team confirms that build choice.
- **Receive-side architecture in the simulations:** four antenna channels → digitized complex samples → covariance/correlation matrix → direction estimator (beamscan, MVDR, or MUSIC) → estimated azimuth/elevation.
- **Steering-side architecture being explored:** calculate the needed phase at each grid position → apply phase shifts (continuous in the ideal model, discrete with switched delay lines in hardware) → signals add in the chosen direction. New scripts compare quantized phase states and two shared row/column shifters.
- **Keep hardware architecture separate from the simulation:** an older proposal specifies 2.45 GHz patches plus a 4×4 Butler matrix with four fixed beams. The current repo baseline and simulations specify 5.8 GHz and investigate switched phase lines. These are different designs; the repo does not show a final hardware decision or measured prototype.

## The physics without jargon

A wave reaches nearby antennas at slightly different times. That creates a phase difference, like several people hearing the same beat at slightly different moments. The phase pattern across the antennas points back toward the transmitter. To steer the array, add the opposite phase offsets so the signals line up in the direction you want.

At half-wavelength spacing, a source 30° from broadside creates a 90° phase step between neighboring elements. Half-wavelength spacing also avoids repeated false beams (grating lobes) over the intended scan range.

## What the algorithms mean

| Method | Plain-language description | Good at | Main limitation |
|---|---|---|---|
| Beamscan | Aim a virtual beam in many directions and choose the direction with the most received power. | Simple, robust baseline; survived the simulated coherent-reflection case. | Broad peaks make nearby sources hard to separate. |
| MVDR | Try each direction while suppressing energy arriving from other directions. | Can separate closer sources than beamscan. | Depends on a reliable signal correlation estimate; can degrade with coherent reflections. |
| MUSIC | Use the measured data's signal/noise structure to find very sharp direction peaks. | Finest separation for multiple independent sources when the model is right. | Needs the number of sources in advance; coherent echoes can break it unless corrected. |
| Forward-backward averaging | Reuse the array data in a mirrored order to repair some correlation problems. | Restored MUSIC in the tested reflection case without throwing away elements. | A model-based correction, not a fix for every real-world error. |
| Spatial smoothing | Average data from overlapping smaller arrays to break source coherence. | Restored MUSIC in tested cases, especially on larger arrays. | Shrinks the effective array and reduces resolution; little room on a 2×2. |

## The simulations worth presenting

1. **One source at azimuth 30°, elevation 20°, SNR 20 dB:** both methods find the location. Beamscan makes a wide hill; MUSIC makes a sharp spike. This is the cleanest explanation of why MUSIC looks more precise.
2. **Array size:** the 2×2 beam is about 60° wide, versus about 26° for the 4×4. The 2×2 has only four elements but can estimate both angles; the 4×4 has 16 and gives a narrower beam.
3. **Two sources:** the 2×2 fails to separate sources that share an array-axis coordinate, even when their angular separation looks large. A 4×4 separated the tested independent sources much more reliably. The 2×2 is a reasonable single-source proof of concept, not a general two-source locator.
4. **Multipath (an echo):** for a four-element line, with two independent sources all methods resolved both every time. When the second arrival was a coherent reflection, beamscan stayed at 100%, MVDR fell to 55%, and MUSIC to 4%. Forward-backward averaging and spatial smoothing restored MUSIC to 100% in that test. A separate 2×2/4×4 comparison also shows recovery behavior, but do not mix those tests' exact setups.
5. **SNR threshold:** the four-element line's single-source test had no gross errors at −5 dB, then roughly 9–10% gross failures at −10 dB. This is a simulated threshold, not a measured receiver sensitivity.
6. **Phase steering:** the new scripts model 1–4-bit phase control (180°, 90°, 45°, 22.5° steps) and compare a shifter per antenna with two shared row/column shifters. Present these as simulation work in progress; the expected steering plot is not in the tracked results folder yet.

## Limits you should say out loud

- These are MATLAB simulations with ideal elements and modeled noise, not measured antenna or chamber results.
- The very small single-source angle errors are best-case simulation values, not expected prototype accuracy.
- Hardware has not been selected/validated in the current project status. Do not describe the older 2.45 GHz Butler design as the current 5.8 GHz prototype.
- A real build needs matched/coherent receive channels or a designed RF network, physical antennas, phase calibration, and controlled angle measurements.

## Likely questions and short answers

- **Why half a wavelength?** It gives useful phase differences while avoiding false repeated beams across the scan range.
- **Why not always use MUSIC?** It is sharper for multiple independent sources, but the echo test broke it; simple beamscan was more reliable there.
- **Why start with 2×2?** Four elements keep the simulation and potential prototype manageable while demonstrating both azimuth and elevation. It costs resolution and has limited multi-source ability.
- **What is the antenna?** The simulation assumes ideal elements. Printed 5.8 GHz patches are a candidate, but the physical anteinna is not validated yet.
- **What is the next proof?** Lock one frequency and hardware architecture, model or measure the actual patch and RF paths, then compare a controlled angle sweep against simulation.

## Suggested 60-second explanation

“Our goal is to find the direction of a 5.8 GHz signal and electronically steer an antenna array toward it. We simulate four elements in a 2×2 grid with half-wavelength spacing. A signal arrives at each antenna with a slightly different phase, and that phase pattern tells us its azimuth and elevation. We compared beamscan, MVDR, and MUSIC. MUSIC gives sharper peaks and can resolve closer independent sources, but coherent echoes can break it, so the simplest method can be more robust. The 2×2 grid proves the two-angle concept, while its wide beam and limited two-source resolution show why a larger array or calibrated hardware is the next step. The current results are simulations; the physical antenna and RF architecture still need to be finalized and measured.”

## Main figures

![2×2, 4×4, and linear array beamwidth comparison](../results/ura2x2_vs_4x4_vs_ula_beamwidth.png)

![Beamscan and MUSIC maps for one source](../results/ura2x2_spectra_az30_el20_snr20.png)

![2×2 MUSIC maps showing source geometry limits](../results/ura2x2_two_source_music_maps.png)

![Two-source resolution comparison between 2×2 and 4×4 arrays](../results/ura4x4_vs_2x2_two_source_resolution.png)

![Multipath comparison across array sizes and algorithms](../results/ura4x4_vs_2x2_multipath.png)
