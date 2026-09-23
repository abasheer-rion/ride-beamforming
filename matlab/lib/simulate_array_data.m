function X = simulate_array_data(Asrc, K, snr_db, gains)
%SIMULATE_ARRAY_DATA  What the antennas receive: the arrivals plus noise.
%
%   X = simulate_array_data(Asrc, K, snr_db) makes K snapshots for the
%   arrivals whose steering vectors are the columns of Asrc (N x L). Each
%   arrival carries its OWN independent unit-power signal, like two
%   separate transmitters.
%
%   X = simulate_array_data(Asrc, K, snr_db, gains) makes the arrivals
%   COHERENT instead: ONE signal arrives along every column of Asrc,
%   scaled by gains(l). That is what multipath is, the same signal
%   arriving a second time off a reflection.
%
%   snr_db is per element, relative to a unit-power source. X is N x K.

[N, L] = size(Asrc);
if nargin < 4 || isempty(gains)
    S = (randn(L, K) + 1j*randn(L, K)) / sqrt(2);   % L independent signals
    X = Asrc * S;
else
    s = (randn(1, K) + 1j*randn(1, K)) / sqrt(2);   % one signal...
    X = (Asrc * gains(:)) * s;                      % ...arriving L times
end
noise_power = 10^(-snr_db/10);
X = X + sqrt(noise_power/2) * (randn(N, K) + 1j*randn(N, K));
end
