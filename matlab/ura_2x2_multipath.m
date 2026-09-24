%% 2x2 URA: multipath, and the one fix that still fits
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Reproduces docs/findings/2026-09-22-multipath-on-the-2x2.md.
%
% Direct path at (az 30, el 20). A reflection arrives from (az -20, el -10)
% at 0.8 amplitude with a random phase each trial. Three cases:
%
%   independent   two separate transmitters (the easy case)
%   coherent      the reflection is a copy of the SAME signal (real multipath)
%   coherent+FB   same data, forward-backward averaged before estimating
%
% Coherent copies make the covariance matrix rank deficient, which is what
% breaks MUSIC and MVDR. Forward-backward averaging restores the rank and
% costs no elements. Spatial smoothing, the other standard fix, is not
% possible on a 2x2 (it would need overlapping subarrays of at least 3).
%
% The old run only reported MUSIC. This one scores all three estimators,
% because the old write-up claimed beamscan "never breaks" under multipath
% and that had only been checked on the 4-element line.
%
% Output:  experiments/ura-2x2-multipath.csv

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
direct   = [30 20];     % [az el] deg
reflect  = [-20 -10];   % [az el] deg
refl_amp = 0.8;
snr_db   = 20;
n_trials = 200;         % old run used 100
grid_deg = 0.5;
methods  = {'beamscan', 'mvdr', 'music'};
rng(5);

%% Run
prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);
src  = [direct; reflect];
Asrc = ura_steering(pos, prm.lambda, src(:,1), src(:,2));

cases = {'independent', 'coherent', 'coherent+FB'};
hits  = zeros(numel(cases), numel(methods));
for t = 1:n_trials
    gains = [1, refl_amp * exp(1j*2*pi*rand)];
    X_ind = simulate_array_data(Asrc, prm.K, snr_db);
    X_coh = simulate_array_data(Asrc, prm.K, snr_db, gains);
    Rs    = {(X_ind*X_ind')/prm.K, (X_coh*X_coh')/prm.K};
    Rs{3} = fb_average(Rs{2});
    for c = 1:numel(cases)
        for m = 1:numel(methods)
            P = doa_spectrum(Rs{c}, scan.A, methods{m}, 2);
            [az_hat, el_hat] = scan_peaks(scan, P, 2);
            hits(c, m) = hits(c, m) + two_sources_resolved(az_hat, el_hat, src(:,1), src(:,2));
        end
    end
end
frac = hits / n_trials;

fprintf('Multipath on the 2x2: direct (%d,%d), reflection (%d,%d) at %.1f amplitude\n', ...
        direct, reflect, refl_amp);
fprintf('SNR %d dB, %d trials. Fraction of trials that found BOTH arrivals:\n\n', snr_db, n_trials);
fprintf('                 beamscan   MVDR   MUSIC\n');
for c = 1:numel(cases)
    fprintf('  %-13s   %5.2f    %5.2f   %5.2f\n', cases{c}, frac(c, :));
end

%% Save the numbers
T = array2table(frac, 'VariableNames', strcat('resolved_', methods), 'RowNames', cases);
T.n_trials = repmat(n_trials, numel(cases), 1);
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-multipath.csv'), 'WriteRowNames', true);
fprintf('\nSaved experiments/ura-2x2-multipath.csv\n');
