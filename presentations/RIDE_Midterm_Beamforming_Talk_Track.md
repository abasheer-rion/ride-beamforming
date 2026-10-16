# Midterm talk track

## Slide 2: Find where a 5.8 GHz signal comes from, then aim a beam

• We use several antennas together.
• First, we estimate where a signal is coming from.
• Then we want to send a signal toward a chosen direction.

## Slide 3: Beamforming has a receive job and a transmit job

• Receiving finds the direction of an incoming signal.
• Transmitting sets the antenna phases so the signal goes toward a chosen direction.
• Most of our results are from receiving. Transmit steering is simulated, but no transmit hardware has been built.

## Slide 4: Our array choices are a line, a 2 by 2, or a 4 by 4

• The ULA is four antennas in a line. It measures one angle axis.
• The 2 by 2 is four antennas in a square. It measures azimuth and elevation.
• The 4 by 4 has sixteen antennas and a narrower beam.
• In the azimuth test, the 2 by 2 beam was about 60 degrees wide. The ULA and 4 by 4 beams were about 26 degrees wide.

## Slide 4: Half wavelength spacing helps prevent false beams

• Lambda is the length of one radio wave. At 5.8 GHz, it is about 51.7 millimeters.
• Half a wavelength is about 25.84 millimeters. That is our 2 by 2 spacing.
• A grating lobe is an unwanted extra strong beam that can look like another source.
• Half wavelength spacing supports a wide scan without an extra visible main beam.
• A narrower scan can sometimes allow wider spacing.

## Slide 5: The first proof uses one known signal and a 2 by 2 array

• We use four elements at 5.8 GHz with 25.84 millimeter spacing.
• The simulation starts with one signal from a known direction.
• We compare the direction estimate with the known answer.
• A real receiver needs four channels that stay aligned in phase.

## Slide 6: Receiving turns four antenna signals into one direction estimate

• MATLAB creates a received signal for each antenna.
• The wave reaches each antenna at a slightly different time, so their phases differ.
• The software compares those phase differences with possible directions.
• The antenna and radio channels are ideal in this simulation. They have not been measured.

## Slide 7: Each method gives a score to every possible direction

• Theta is the direction we are checking. The letter a is the phase pattern expected across the antennas.
• Beamscan: P equals a conjugate transpose times R times a, divided by a conjugate transpose times a. In plain terms, it checks each direction and measures its power.
• MVDR: P equals one divided by a conjugate transpose times the inverse of R times a. It reduces responses from other directions.
• MUSIC: P equals one divided by a conjugate transpose times the noise pattern times a. It looks for directions that do not fit the noise.
• R describes how the received channels vary together. The noise pattern comes from R.

## Slide 8: Transmit steering sets phases so waves add toward the target

• We set a phase for each antenna path.
• The waves add in the direction we choose.
• The steering pattern is simulated. We have not built or measured a transmitter.

## Slide 9: With one clean source, beamscan and MUSIC point to the same place

• The white circle is where the simulated source really is.
• Beamscan gives a wider bright area around it.
• MUSIC gives a sharper peak at the same place.
• This is one clean example, not proof that MUSIC is always more accurate.

## Slide 10: Only MUSIC split this 14° pair in one simulated sample

• The two sources are 14.1 degrees apart. The gray lines mark their real directions.
• The blue beamscan and orange MVDR curves make one broad response between them.
• The yellow MUSIC curve has two peaks at the real source directions.
• This chart is one sample with 200 snapshots. In the 100 trial test for this layout, MUSIC found both sources every time. The other methods did not.

## Slide 11: Across nine directions, the simulated 2 by 2 error stayed below 0.22°

• We tested nine azimuths from minus 60 to plus 60 degrees.
• Elevation stayed at 20 degrees. Each angle had 300 trials at 20 dB.
• Azimuth error was about 0.10 to 0.21 degrees. Elevation error was about 0.09 to 0.10 degrees.
• These are ideal simulation results, not measured hardware accuracy.

## Slide 12: For two signals at the same height, the 4 by 4 resolved far more

• We tested two independent signals 10 degrees apart at the same elevation.
• MUSIC on the 2 by 2 found both in 1 out of 100 trials.
• MUSIC on the 4 by 4 found both in all 100 trials.
• The result changes with source layout. The 2 by 2 did better on diagonal pairs.

## Slide 13: The 4 by 4 worked at weaker signal levels in this test

• Each panel is one array. Each colored line is one method.
• A miss means the angle estimate was more than 5 degrees wrong.
• Each point is based on 300 trials for that method and signal level.
• No misses were seen from minus 5 dB on the ULA, 0 dB on the 2 by 2, and minus 10 dB on the 4 by 4.
• These are simulations, not radio sensitivity measurements.

## Slide 14: Averaging raised 2 by 2 MUSIC from 13.5% to 98.5% on echo trials

• An echo is a delayed copy of the signal arriving from another direction.
• Plain MUSIC found both paths in 13.5 percent of the 2 by 2 trials.
• Forward backward averaging raised that to 98.5 percent.
• On the 4 by 4, MUSIC found both paths in 96 percent. Spatial smoothing raised that to 100 percent in this test.

## Slide 15: The hardware concept stays 2 by 2; the steering circuit is still open

• All options use the same four antenna elements.
• Switched delay lines give a set of steering angles.
• Phase shifters allow finer steering but need control for each path.
• A fixed beam network, such as a Butler style network, offers preset directions.
• We have not chosen or built the hardware.

## Slide 16: Next, prove the receive idea with a known signal, then choose hardware

• Confirm the one signal demonstration and scan angles.
• Choose the 2 by 2 antenna and radio paths.
• Measure and correct phase differences between channels.
• Compare real receive measurements with the simulation.
• Add transmit steering after the receive proof works.

## Slide 17: What we know so far

• The 2 by 2 uses four antennas and measures two angles.
• The three methods were close on a clean single signal.
• The 4 by 4 separated a difficult same height pair more often.
• Echoes changed which method worked best.
• We need real measurements before making hardware performance claims.
