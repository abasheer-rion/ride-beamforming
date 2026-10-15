### Ideal 2×2 Butler Receiving-Beam Simulation

**Objective:** Determine how each of the four beam ports responds to signals arriving from different directions.

**Setup:** Model a 2×2 receiving array at 5.8 GHz with half-wavelength antenna spacing (approximately 25.84 mm). Use an ideal two-dimensional Butler network with equal-magnitude coefficients and quadrature phase combinations along both array axes. Assume a far-field source, ideal antenna elements, and no noise, losses, or mutual coupling.

**Procedure:**

1. Keep the antenna array and Butler network fixed.
2. Sweep the incoming source’s azimuth and elevation from −90° to +90° in 1° steps.
3. Calculate the received signal at each antenna.
4. Apply the Butler network and calculate the power at all four beam ports.
5. Plot one receiving-power map per port and identify its peak direction.
6. Compare the four port powers for a source at 30° azimuth and 20° elevation.
7. Verify that the ideal network preserves total input power.

**Results to record:** The four beam maps, the peak azimuth and elevation of each port, and the port-power comparison for the example source. These results establish a reference for later simulations with noise and component imperfections.
