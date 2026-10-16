# SNR comparison regression test

Run `runtests('matlab/tests/test_snr_all_algorithms.m')` in MATLAB.

This end-to-end test reruns the deterministic 10,800-input SNR simulation and
checks that all 3 arrays, all 3 estimators, all 12 SNR settings, and the saved
5-degree gross-miss transition counts are present. Each generated data set is
scored by all three estimators. A passing result confirms the simulation and
published comparison output match the fixed-seed baseline; it is not a hardware
measurement.
