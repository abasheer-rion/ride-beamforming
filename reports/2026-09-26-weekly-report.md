# ECS 1192: "Beamforming" Group

**DATE:** September 26, 2026
**TO:** Nayan Sarker, Instructor
**FROM:** Ayan Basheer, Dhruv Patel, Mamadou Balde
**SUBJECT:** Weekly Report, 09/20/2026 - 09/26/2026

## ACTIONS TAKEN

- Changed the operating frequency from 2.45 GHz to **5.8 GHz**. Wavelength is
  51.688 mm, so half wavelength element spacing is **25.844 mm**. The 61 mm
  spacing in our earlier material was designed around 2.45 GHz and is retired.
- Refocused the project on software, theory and simulation per instructor
  direction. Hardware is now a secondary track.
- Installed MATLAB R2026a with Phased Array System Toolbox, Antenna Toolbox,
  Signal Processing Toolbox, DSP System Toolbox, Communications Toolbox and RF
  Toolbox, all available free on the UTD campus wide licence.
- Created a GitHub repository: <https://github.com/abasheer-rion/ride-beamforming>
- Literature review on direction finding and beamforming algorithms:
  conventional beamscan (Bartlett), MVDR/Capon, and MUSIC. Derived the steering
  vector from path difference and wrote up the full derivation.
- Built a four element uniform linear array model at 5.8 GHz from first
  principles, with no toolbox dependencies, and verified the hand calculation:
  a source at 30 degrees produces a **90.00 degree** progressive phase shift
  between adjacent elements, exactly as `dphi = pi*sin(theta)` predicts for
  half wavelength spacing.
- Implemented beamscan, MVDR and MUSIC direction of arrival estimators and
  conventional beam steering. All three locate a source at 30 degrees to within
  0.07 degrees, and the computed weights steer the main lobe onto it.
- Checked our written from scratch implementation against the Phased Array System
  Toolbox on identical data. Phase step, beamscan and MUSIC agree to three
  decimal places, confirming the model is correct.
- Ran three parameter sweeps:
  - **Angle sweep**, -60 to +60 degrees, 200 trials per angle. RMSE goes from
    0.040 degrees at broadside to 0.084 degrees at 60 degrees, a factor of 2.12.
  - **SNR sweep**, -10 to +30 dB, 300 trials per point. Error doubles for every
    5 dB lost. The array hits a threshold between -5 and -10 dB, where roughly
    10 percent of trials miss by more than 5 degrees.
  - **Two source resolution**, separations of 5 to 40 degrees, 100 trials each.
    MUSIC reliably resolves down to **5 degrees**, MVDR to **12 degrees**, and
    conventional beamscan needs **40 degrees**.

- Moved the design from a four element linear array to a **2x2 uniform
  rectangular array**. A linear array is symmetric about its own axis so it can
  only ever recover one angle. The grid measures phase along two axes and returns
  azimuth and elevation. Verified: a source at azimuth 30, elevation 20 is
  estimated at azimuth 30.0, elevation 20.0. 2x2 is the proof of concept and we
  scale to 4x4 when time and budget allow.
- Measured what the grid costs. The 2x2 has a 60 degree azimuth beamwidth against
  26 degrees for the linear array, because the same four elements are now split
  across two axes. A 4x4 recovers that 26 degrees and gives it in elevation too.
  The 2x2 does have one advantage: with two elements per axis it produces no
  sidelobes at all, where the 4x4 and the linear array both leak at 11.3 dB.
- Ran the multipath test. With a coherent reflection MUSIC drops from resolving
  both arrivals every time to 4 times in 100, and MVDR drops to 55 percent. Plain
  beamscan is unaffected. Forward backward averaging and spatial smoothing both
  restore MUSIC to 100 percent.
- Confirmed 5.8 GHz is consistent with the other groups in the class.

## ACTIONS TO TAKE

- Rerun the angle, SNR and resolution sweeps on the 2x2 grid. The linear array
  numbers are a baseline and the physics carries over, but the numbers do not.
- Work out how badly spatial smoothing hurts on a 2x2. On four elements in a line
  it already costs an effective element. On a 2x2 there is almost nothing left to
  smooth over, so the multipath fix may not be available to us at this size.
- Spacing sweep with `d` set to a full wavelength, to produce grating lobes
  deliberately and document why 25.844 mm is the correct choice.
- Replace the isotropic elements with a real 5.8 GHz microstrip patch modelled in
  Antenna Toolbox, and quantify how mutual coupling degrades the angle estimates.
- Reproduce the MathWorks switched-beam Butler matrix example at 5.8 GHz, which
  keeps the hardware architecture progressing in simulation.
- Meet with the TA to confirm whether PCB fabrication comes out of the $100
  budget.

## COMMENTS

The most useful thing we learned this week was not what we set out to check. On a
single source, and again across the whole SNR range, beamscan, MVDR and MUSIC
agreed to three decimal places. From that alone you would conclude the algorithm
does not matter and just use the simplest one. Two later tests showed that is
wrong in both directions. With two independent sources MUSIC resolves eight times
finer than beamscan. With a coherent reflection, which is what multipath actually
is, MUSIC falls apart while beamscan does not notice. So the ranking flips
depending on which test you run, and we will need to say which conditions any
accuracy figure applies to.

Our main constraint is element count. Four elements in a line gave a beamwidth of
about 26 degrees. Splitting the same four across a 2x2 grid widens that to 60
degrees in azimuth, which is the price of getting elevation at all. Going to 4x4
would put azimuth back at 26 degrees and give the same in elevation, which is why
we want to scale up once the 2x2 is proven.

The multipath fix worries us. Spatial smoothing restores MUSIC completely, but it
works by splitting the array into overlapping subarrays, and on four elements
there is barely anything to split. On a 2x2 grid there may be nothing usable at
all. Forward backward averaging also worked and does not cost an element, so that
is where we will start.

All code, derivations, sweep data and figures are in the repository.
