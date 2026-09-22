# Team Proposal: RF Signal Direction Finder and Beam Steering System

Written by Mamadou Balde. Agreed by the team (Ayan Basheer, Dhruv Patel, Mamadou Balde) on Sept 17, 2026. Saved here as sent.

## Brief Project Overview

The goal of this project is to build a system that can determine the direction from which a wireless radio signal is coming and electronically focus its response toward that direction.

The system will use four antennas placed next to each other. Because the antennas are located at different positions, the same radio signal will reach each antenna with slightly different timing and phase. A computer will analyze these differences to estimate the direction of the signal.

After finding the direction, the system will use beamforming to electronically adjust and combine the antenna signals so that the system has a stronger response in the desired direction.

The project will first be developed in MATLAB through simulation and then tested using real RF hardware and, if available, a Software-Defined Radio (SDR).

## Methodology and Design Techniques

1. Learn the basic concepts of RF signals, wavelength, phase, antennas, and antenna arrays.
2. Create a four-antenna array model in MATLAB.
3. Simulate an RF signal arriving from different directions.
4. Analyze the differences between the signals received by the four antennas.
5. Develop a direction-finding algorithm that estimates where the signal is coming from.
6. Develop a beamforming algorithm that electronically changes the system's response toward a selected direction.
7. Build or assemble a physical four-antenna array.
8. Use an RF transmitter and receiver/SDR to collect real measurements.
9. Test the system with the transmitter placed at different known angles.
10. Compare the measured results with the MATLAB simulations and evaluate the accuracy of the system.

## Required Software

- MATLAB
- MATLAB Phased Array System Toolbox, if available
- Python (optional)
- GNU Radio (optional, depending on the SDR used)

## Required Hardware / Components

- Four identical RF antennas
- Multi-channel SDR or suitable RF receiver
- RF signal generator or controlled RF transmitter
- Coaxial RF cables and connectors
- Computer
- Antenna mounting structure

## Optional Laboratory Equipment

- Spectrum analyzer
- RF power meter
- RF attenuators
- RF splitters/combiners
- RF phase shifters

The exact hardware will depend on equipment available through UTD/RIDE. Existing laboratory equipment should be used whenever possible.

## Expected Outcomes and Deliverables

By the end of the project, the team should have:

1. A MATLAB simulation of a four-antenna RF array.
2. A working program that estimates the direction of an RF signal.
3. A beamforming program that electronically steers the system toward different directions.
4. A physical four-antenna RF prototype.
5. A demonstration using a controlled RF transmitter.
6. Experimental measurements showing how accurately the system can determine the signal direction.
7. A comparison between simulated and real-world results.
8. Documentation explaining the hardware, software, algorithms, testing procedure, and results.

## Optional Advanced Demonstration

If the core system is working successfully, the team may extend the project to track a moving RF source or demonstrate the system using an RF transmitter mounted on a small UAV.
