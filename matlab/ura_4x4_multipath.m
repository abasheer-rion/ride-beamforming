%% 4x4 URA: multipath, and whether BOTH fixes are back. Compared with the 2x2
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Same test as ura_2x2_multipath.m, on a 4x4 grid. Direct path at
% (az 30, el 20), reflection from (az -20, el -10) at 0.8 amplitude with a
% random phase each trial. Cases:
%
%   independent     two separate transmitters (the easy case)
%   coherent        the reflection is a copy of the SAME signal (real multipath)
%   coherent+FB     forward-backward averaging first (the only fix on a 2x2)
%   coherent+SS     2D spatial smoothing: average the covariance of the four
%                   overlapping 3x3 sub-grids, then search with a 3x3 array.
%                   Impossible on a 2x2, possible on a 4x4. Costs aperture:
%                   the result behaves like a 3x3 array.
%
% Predictions: beamscan should now see both arrivals (57 deg apart, beam 26
% deg). Coherent multipath still breaks MUSIC and MVDR. FB and SS should
% each restore them, which would confirm the "both fixes come back at 4x4"
% claim in docs/findings/2026-09-22-multipath-on-the-2x2.md.
%
% Output:  experiments/ura-4x4-multipath.csv
%          results/ura4x4_vs_2x2_multipath.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
direct   = [30 20];     % [az el] deg
reflect  = [-20 -10];   % [az el] deg
refl_amp = 0.8;
snr_db   = 20;
n_trials = 200;
grid_deg = 0.5;
methods  = {'beamscan', 'mvdr', 'music'};
rng(15);

%% Arrays: the full 4x4, and the 3x3 that spatial smoothing leaves behind
prm      = ride_params();
pos      = ura_positions(4, 4, prm.d);
scan     = make_scan_grid(pos, prm.lambda, grid_deg);
pos_sub  = ura_positions(3, 3, prm.d);
scan_sub = make_scan_grid(pos_sub, prm.lambda, grid_deg);
sub_idx  = subgrid_indices(4, 4, 3, 3);   % the four overlapping 3x3 sub-grids

src  = [direct; reflect];
Asrc = ura_steering(pos, prm.lambda, src(:,1), src(:,2));

%% Run
cases = {'independent', 'coherent', 'coherent+FB', 'coherent+SS'};
hits  = zeros(numel(cases), numel(methods));
for t = 1:n_trials
    gains = [1, refl_amp * exp(1j*2*pi*rand)];
    X_ind = simulate_array_data(Asrc, prm.K, snr_db);
    X_coh = simulate_array_data(Asrc, prm.K, snr_db, gains);
    R_coh = (X_coh*X_coh')/prm.K;
    Rs    = {(X_ind*X_ind')/prm.K, R_coh, fb_average(R_coh), spatial_smooth(R_coh, sub_idx)};
    for c = 1:numel(cases)
        if strcmp(cases{c}, 'coherent+SS'), sc = scan_sub; else, sc = scan; end
        for m = 1:numel(methods)
            P = doa_spectrum(Rs{c}, sc.A, methods{m}, 2);
            [az_hat, el_hat] = scan_peaks(sc, P, 2);
            hits(c, m) = hits(c, m) + two_sources_resolved(az_hat, el_hat, src(:,1), src(:,2));
        end
    end
end
frac = hits / n_trials;

%% Print, next to the 2x2
S = readtable(fullfile(repo, 'experiments', 'ura-2x2-multipath.csv'), 'ReadRowNames', true);
fprintf('Multipath: direct (%d,%d), reflection (%d,%d) at %.1f amplitude, SNR %d dB, %d trials\n', ...
        direct, reflect, refl_amp, snr_db, n_trials);
fprintf('Fraction of trials that found BOTH arrivals:\n\n');
fprintf('                 ------ 2x2 ------      ------ 4x4 ------\n');
fprintf('                 beamscan MVDR MUSIC    beamscan MVDR MUSIC\n');
for c = 1:numel(cases)
    if any(strcmp(S.Properties.RowNames, cases{c}))
        s2 = S{cases{c}, {'resolved_beamscan', 'resolved_mvdr', 'resolved_music'}};
        fprintf('  %-13s   %5.2f  %5.2f %5.2f     ', cases{c}, s2);
    else
        fprintf('  %-13s   (not possible)          ', cases{c});
    end
    fprintf('%5.2f  %5.2f %5.2f\n', frac(c, :));
end

%% Save the numbers
T = array2table(frac, 'VariableNames', strcat('resolved_', methods), 'RowNames', cases);
T.n_trials = repmat(n_trials, numel(cases), 1);
writetable(T, fullfile(repo, 'experiments', 'ura-4x4-multipath.csv'), 'WriteRowNames', true);

%% Plot: grouped bars, 2x2 next to 4x4
fig = figure('Name', '4x4 vs 2x2 multipath', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
S4 = S{:, {'resolved_beamscan', 'resolved_mvdr', 'resolved_music'}};
panels = {S4, frac};
labels = {S.Properties.RowNames, cases};
names  = {'2x2 (spatial smoothing not possible)', '4x4'};
for k = 1:2
    ax = nexttile(tl);
    bar(ax, categorical(labels{k}, labels{k}), panels{k});
    grid(ax, 'on'); ylim(ax, [0 1.05]);
    ylabel(ax, 'fraction of trials that found both arrivals');
    title(ax, names{k});
    legend(ax, 'beamscan', 'MVDR', 'MUSIC', 'Location', 'northoutside', 'Orientation', 'horizontal');
end
title(tl, sprintf('Direct (%d, %d) + reflection (%d, %d) at %.1f amplitude, SNR %d dB', ...
                  direct, reflect, refl_amp, snr_db));
exportgraphics(fig, fullfile(repo, 'results', 'ura4x4_vs_2x2_multipath.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-4x4-multipath.csv and results/ura4x4_vs_2x2_multipath.png\n');

%% ------------------------------------------------------------------------
function idx = subgrid_indices(Ny, Nz, my, mz)
% Element indices of every my x mz sub-grid that fits in an Ny x Nz grid,
% one column per sub-grid, in the same element order as ura_positions
% (z fastest). A 4x4 holds four overlapping 3x3 sub-grids.
idx = [];
for oy = 0:(Ny - my)
    for oz = 0:(Nz - mz)
        [IZ, IY] = ndgrid(oz + (1:mz), oy + (1:my));
        idx(:, end+1) = (IY(:) - 1) * Nz + IZ(:); %#ok<AGROW>
    end
end
end

function Rs = spatial_smooth(R, idx)
% 2D spatial smoothing: average the covariance matrices of the sub-grids.
% Each sub-grid sees the two coherent arrivals with a different relative
% phase, so averaging breaks the lock-step, like FB averaging does.
Rs = zeros(size(idx, 1));
for k = 1:size(idx, 2)
    Rs = Rs + R(idx(:, k), idx(:, k));
end
Rs = Rs / size(idx, 2);
end
