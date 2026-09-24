# Image catalog

Every picture we pull into the explainer lives in this folder with an entry
here. One entry per file: what it shows, where it came from, who made it, the
settings behind it, and where we use it. Add new images the same way.

Fields:

- **Shows**: what a reader sees, in plain words
- **Source**: where the file came from (repo path and commit, or URL)
- **Made by**: person and tool or script
- **Created**: when the original was made
- **Settings**: the simulation or capture parameters behind it
- **Size**: pixels, and the first 12 characters of its SHA-256
- **Grabbed**: date copied here
- **Used in**: which part of the explainer
- **Notes**: anything that trips people up

---

## ura2x2_grating_lobes_pattern_cut.png

- **Shows**: the 2x2 beam steered to azimuth 30, drawn four times as the
  element spacing grows from 0.5 to 1.0 wavelengths. Only half a wavelength
  keeps a single full-height peak. At 0.75 a second full-height peak sits near
  -56, and at a full wavelength it sits at -30, as tall as the real beam.
- **Source**: `ride-beamforming` repo, `results/ura2x2_grating_lobes_pattern_cut.png`,
  commit `e48e685`
- **Made by**: Dhruv Patel, MATLAB, `matlab/ura_2x2_grating_lobes.m`
- **Created**: 24 Sep 2026
- **Settings**: 5.8 GHz, 2x2 grid, ideal elements, beam steered to azimuth 30,
  spacing 0.50, 0.60, 0.75 and 1.00 wavelengths, azimuth cut, no noise (a
  pure beam pattern)
- **Size**: 1484 x 992 px, sha256 `def3b8b3c92c`
- **Grabbed**: 24 Sep 2026
- **Used in**: explainer section 3, "What a beam looks like"
- **Notes**: the copy appears once spacing passes lambda / (1 + sin 30) =
  0.667 lambda. The 0.60 curve rises near -90 because the copy is just outside
  the visible range, not yet inside it.

## ura2x2_spectra_az30_el20_snr20.png

- **Shows**: two direction maps for one transmitter on the 2x2 grid. Left is
  beamscan, a wide yellow blob around the source. Right is MUSIC, a single
  sharp spike on the source. White circle marks the true direction (azimuth
  30, elevation 20). Colour scale runs 0 to -30 dB.
- **Source**: `ride-beamforming` repo, `results/ura2x2_spectra_az30_el20_snr20.png`,
  commit `e1db6ec` (pull request #1)
- **Made by**: Dhruv Patel, MATLAB, `matlab/ura_2x2_single_source.m`
- **Created**: 23 Sep 2026, 15:15
- **Settings**: 5.8 GHz, 25.844 mm spacing, 2x2 grid, ideal (isotropic)
  elements, 200 snapshots, SNR 20 dB, 0.5 degree search grid, fixed seed
- **Size**: 1870 x 827 px, sha256 `1ead9dd19c27`
- **Grabbed**: 24 Sep 2026
- **Used in**: explainer section 5, "Three ways to find the direction"
- **Notes**: exported in light theme on purpose so it pastes cleanly into
  reports. The yellow patch on the far left of the beamscan map is the 60 degree
  beam wrapping toward the edge, not a second source.

## ura2x2_two_source_music_maps.png

- **Shows**: three MUSIC maps, each with two transmitters circled. Layout A
  (same elevation) and layout C (same grid column) come out as a ridge, a whole
  line of directions that look equally likely, so the two cannot be told apart.
  Layout B (diagonal) gives two clean spikes.
- **Source**: `ride-beamforming` repo, `results/ura2x2_two_source_music_maps.png`,
  commit `e1db6ec` (pull request #1)
- **Made by**: Dhruv Patel, MATLAB, `matlab/ura_2x2_two_source.m`
- **Created**: 23 Sep 2026, 15:17
- **Settings**: 5.8 GHz, 25.844 mm spacing, 2x2 grid, two equal power
  independent sources, SNR 20 dB, 200 snapshots, separation parameter 40.
  A: (-20, 0) and (20, 0). B: (-20, -20) and (20, 20). C: (20, 0) and (26.5, 40).
- **Size**: 2336 x 786 px, sha256 `25936eb611f3`
- **Grabbed**: 24 Sep 2026
- **Used in**: explainer section 6, "Two transmitters at once"
- **Notes**: layout C is the case that corrected our old rule. The two sources
  differ in both azimuth and elevation and still fail, because they share
  `cos(el)*sin(az)`.
