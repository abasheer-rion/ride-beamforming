# Bandpass filter in front of the power detector

The receive chain is antennas → phase shifters → combiner → LNA → **bandpass**
→ AD8318 → STM32. The AD8318 measures everything from 1 MHz to 8 GHz, so
without a filter it hears 2.4 GHz Wi-Fi and, once there is an LNA in front of
it, the LNA's own noise across 0.5–8 GHz. Script: `matlab/bandpass_filter.m`.
Numbers in `bandpass-filter-designs.csv`, `bandpass-filter-tolerance.csv`,
`bandpass-filter-em.csv`.

Board: FR4, εr 4.4, tan δ 0.02, 1.6 mm (same as `phase_shifter_2bit.m`).
A resonator on this board has an unloaded Q of about **52**, and that loss
drives everything below.

## Width and order

0.1 dB Chebyshev, circuit model. Rejection is relative to the passband.

```
 N   FBW   loss@5.8   2.44 GHz   5.18 GHz   noise BW
 3    5%    5.2 dB     86 dB      30 dB     379 MHz
 3   10%    2.7 dB     71 dB      14 dB     778 MHz
 3   15%    1.8 dB     61 dB       5 dB    1188 MHz
 3   20%    1.3 dB     54 dB       1 dB    1601 MHz
 5    5%   11.4 dB    156 dB      62 dB     242 MHz
 5   10%    5.8 dB    131 dB      36 dB     529 MHz
 5   15%    3.9 dB    115 dB      18 dB     837 MHz
 5   20%    2.9 dB    104 dB       5 dB    1154 MHz
```

Loss goes up roughly as (number of resonators) / (bandwidth), because FR4 is
lossy. Every design rejects 2.4 GHz Wi-Fi by more than 50 dB, so three
resonators are plenty. No filter can remove Wi-Fi channels 149–165
(5.735–5.835 GHz): they sit inside our own band.

## FR4 tolerance

εr from 4.2 to 4.7 moves the centre from 5.93 to 5.62 GHz. Worst loss at
5.8 GHz over that range:

```
 N   FBW    nominal   worst
 3    5%     5.2      8.4 dB
 3   10%     2.7      3.0 dB
 3   15%     1.8      1.9 dB
 5    5%    11.4     21.6 dB
 5   10%     5.8      6.7 dB
```

Narrow filters fall off 5.8 GHz when the board's εr is off. 10% and wider
barely notice.

## Noise floor and range

Two PMA3-83LN+ in a row (38 dB), filter after them, 0 dBm beacon, 2 dBi
antennas, 6 dB array gain, 4 dB board loss, free space, **10 dB margin**.

```
              floor     range (εr 4.4)   range (worst εr)
 no filter   -73 dBm        12 m              12 m
 N=3  5%     -86 dBm        52 m              36 m
 N=3 10%     -83 dBm        36 m              35 m
 N=3 20%     -80 dBm        25 m              25 m
 N=5 10%     -85 dBm        44 m              39 m
```

With this much LNA gain the floor is thermal noise in the filter's bandwidth,
not the detector, so the filter roughly **triples the range**. These ranges
are lower than the hand estimate in the hardware notes, which assumed a
150 MHz filter; on FR4 a filter that narrow loses too much.

## Printed coupled-line filter (EM)

N = 3, 10% FBW, from RF PCB Toolbox `filterCoupledLine`, solved in EM.
`design()` put the centre at about 5.35 GHz, so the coupled lengths are
scaled by 0.922.

- Lines 2.18 / 2.93 / 2.93 / 2.18 mm wide, **gaps 0.29 / 1.42 / 1.42 / 0.29 mm**,
  each section 6.59 mm long.
- At 5.8 GHz: S21 **−4.9 dB**, S11 −14.4 dB. Best S21 −4.6 dB at 5.85 GHz.
- That is about 2 dB worse than the circuit model (2.7 dB), and the passband is
  narrower. The circuit model leaves out radiation and coupled-line effects.
- The 0.29 mm end gaps are the tightest feature. Check the mill or fab can
  hold them.

## What to build

**Three resonators, about 10% bandwidth.** It rejects 2.4 GHz Wi-Fi by 70 dB,
loses about 3 dB in the circuit model and about 5 dB printed, and stays
within 0.4 dB when FR4's εr is anywhere in 4.2–4.7.

Not modelled: the spurious passband of a coupled-line filter near 2 × 5.8 GHz
(the LNA rolls off by 8 GHz, but the detector reads to 8 GHz), connectors,
and the real board. Measure it on the VNA.
