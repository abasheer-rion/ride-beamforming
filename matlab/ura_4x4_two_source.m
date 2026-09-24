%% 4x4 URA: can it tell two sources apart? Compared with the 2x2
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Same test as ura_2x2_two_source.m, on a 4x4 grid. Two equal-power
% INDEPENDENT sources, walked apart, 20 dB SNR. Same three layouts:
%
%   A. same elevation (0), different azimuth
%   B. different azimuth AND different elevation (diagonal)
%   C. different azimuth AND elevation, but lined up in the same COLUMN
%      of the grid, i.e. the same cos(el)*sin(az)
%
% On the 2x2, A and C never worked: two elements per axis can only pin down
% one value per axis. The 4x4 has FOUR per axis, which should be enough to
% separate two sources along one axis, so the prediction is that A and C
% now work, and everything resolves at smaller separations than on the 2x2.
% The separations start lower than the 2x2 sweep to find where the 4x4 gives up.
%
% Output:  experiments/ura-4x4-two-source.csv
%          results/ura4x4_vs_2x2_two_source_resolution.png
%          results/ura4x4_two_source_music_maps.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
seps     = [4 6 8 10 15 20 30 40 60 100];   % [deg] separation parameter
snr_db   = 20;
n_trials = 100;
grid_deg = 0.5;
methods  = {'beamscan', 'mvdr', 'music'};
rng(13);

%% Layouts: each returns [az1 el1; az2 el2] for a separation s
layouts = struct( ...
  'name', {'A same elevation', 'B diagonal', 'C same grid column'}, ...
  'src',  {@(s) [-s/2 0; s/2 0], ...
           @(s) [-s/2 -s/2; s/2 s/2], ...
           @(s) column_pair(s)});

prm  = ride_params();
pos  = ura_positions(4, 4, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

%% Run
rows = {};
fprintf('4x4, two independent sources, SNR %d dB, %d trials per point\n', snr_db, n_trials);
for L = 1:numel(layouts)
    fprintf('\nLayout %s\n', layouts(L).name);
    fprintf('   s    source 1        source 2        true sep   beamscan  mvdr   music\n');
    for s = seps
        src   = layouts(L).src(s);
        if isempty(src), continue; end   % layout C has no geometry for big s
        Asrc  = ura_steering(pos, prm.lambda, src(:,1), src(:,2));
        true_sep = angular_error(src(1,1), src(1,2), src(2,1), src(2,2));
        hits  = zeros(1, 3);
        for t = 1:n_trials
            X = simulate_array_data(Asrc, prm.K, snr_db);
            R = (X * X') / prm.K;
            for m = 1:3
                P = doa_spectrum(R, scan.A, methods{m}, 2);
                [az_hat, el_hat] = scan_peaks(scan, P, 2);
                hits(m) = hits(m) + two_sources_resolved(az_hat, el_hat, src(:,1), src(:,2));
            end
        end
        frac = hits / n_trials;
        fprintf('  %3d  (%+6.1f,%+5.1f)  (%+6.1f,%+5.1f)   %6.1f     %5.2f   %5.2f  %5.2f\n', ...
                s, src(1,1), src(1,2), src(2,1), src(2,2), true_sep, frac);
        rows(end+1, :) = {layouts(L).name, s, src(1,1), src(1,2), src(2,1), src(2,2), ...
                          true_sep, frac(1), frac(2), frac(3), n_trials}; %#ok<SAGROW>
    end
end

%% Save the numbers
T = cell2table(rows, 'VariableNames', {'layout', 'sep_param_deg', 'az1_deg', 'el1_deg', ...
    'az2_deg', 'el2_deg', 'true_sep_deg', 'resolved_beamscan', 'resolved_mvdr', ...
    'resolved_music', 'n_trials'});
writetable(T, fullfile(repo, 'experiments', 'ura-4x4-two-source.csv'));

%% Smallest separation each method resolves (>= 90% of trials), 2x2 vs 4x4
S = readtable(fullfile(repo, 'experiments', 'ura-2x2-two-source.csv'));
fprintf('\nSmallest true separation resolved in >= 90%% of trials (deg):\n');
fprintf('  layout                 array   beamscan    mvdr   music\n');
for L = 1:numel(layouts)
    for arr = {'2x2', '4x4'}
        if strcmp(arr{1}, '2x2'), D = S; else, D = T; end
        k = strcmp(D.layout, layouts(L).name);
        fprintf('  %-20s   %s ', layouts(L).name, arr{1});
        for col = {'resolved_beamscan', 'resolved_mvdr', 'resolved_music'}
            fprintf('%9s', first_reliable(D.true_sep_deg(k), D.(col{1})(k)));
        end
        fprintf('\n');
    end
end

%% Plot 1: resolved fraction vs separation, one panel per layout, 2x2 vs 4x4
fig1 = figure('Name', '4x4 vs 2x2 two-source resolution', 'Color', 'w', 'Position', [100 100 1300 400]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 3, 'TileSpacing', 'compact');
for L = 1:numel(layouts)
    ax = nexttile(tl);
    k4 = strcmp(T.layout, layouts(L).name);
    k2 = strcmp(S.layout, layouts(L).name);
    plot(ax, S.true_sep_deg(k2), S.resolved_music(k2), ':o', 'LineWidth', 1.4, 'Color', [0.5 0.5 0.5]);
    hold(ax, 'on');
    plot(ax, T.true_sep_deg(k4), T.resolved_beamscan(k4), '-s', 'LineWidth', 1.4);
    plot(ax, T.true_sep_deg(k4), T.resolved_mvdr(k4), '-d', 'LineWidth', 1.4);
    plot(ax, T.true_sep_deg(k4), T.resolved_music(k4), '-^', 'LineWidth', 1.4);
    grid(ax, 'on'); ylim(ax, [-0.05 1.05]); xlim(ax, [0 inf]);
    xlabel(ax, 'true angle between the two sources (deg)'); ylabel(ax, 'fraction resolved');
    title(ax, layouts(L).name);
    if L == 1
        legend(ax, '2x2 MUSIC', '4x4 beamscan', '4x4 MVDR', '4x4 MUSIC', 'Location', 'east');
    end
end
title(tl, sprintf('Two independent sources, SNR %d dB, %d trials per point', snr_db, n_trials));
exportgraphics(fig1, fullfile(repo, 'results', 'ura4x4_vs_2x2_two_source_resolution.png'), 'Resolution', 200);

%% Plot 2: MUSIC maps at s = 40, same as the 2x2 figure, now on the 4x4
% On the 2x2, layouts A and C gave a ridge. Here they should give two spots.
fig2 = figure('Name', '4x4 two-source MUSIC maps', 'Color', 'w', 'Position', [100 100 1300 400]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, 3, 'TileSpacing', 'compact');
rng(14);
for L = 1:numel(layouts)
    src  = layouts(L).src(40);
    Asrc = ura_steering(pos, prm.lambda, src(:,1), src(:,2));
    X    = simulate_array_data(Asrc, prm.K, snr_db);
    P    = reshape(doa_spectrum((X*X')/prm.K, scan.A, 'music', 2), scan.size);
    ax   = nexttile(tl);
    imagesc(ax, scan.az, scan.el, 10*log10(P / max(P(:))));
    set(ax, 'YDir', 'normal'); axis(ax, 'equal', 'tight'); clim(ax, [-30 0]);
    hold(ax, 'on');
    plot(ax, src(:,1), src(:,2), 'wo', 'MarkerSize', 12, 'LineWidth', 1.5);
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'elevation (deg)');
    title(ax, layouts(L).name);
end
colorbar(ax);
title(tl, '4x4 MUSIC maps, true sources circled. Compare with the 2x2 ridges.');
exportgraphics(fig2, fullfile(repo, 'results', 'ura4x4_two_source_music_maps.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-4x4-two-source.csv and two plots in results/\n');

%% ------------------------------------------------------------------------
function src = column_pair(s)
% Two sources with DIFFERENT azimuth and elevation that still share
% cos(el)*sin(az), so they sit in the same column of the grid's view.
% Source 1 at (az 20, el 0); source 2 at el s, with az chosen to match.
% Returns [] when no such azimuth exists (s above about 70 deg).
az1 = 20;  el1 = 0;  el2 = s;
u_y = cosd(el1) * sind(az1);
if el2 >= 90 || u_y / cosd(el2) > 1
    src = [];
    return;
end
src = [az1 el1; asind(u_y / cosd(el2)) el2];
end

function txt = first_reliable(sep, frac)
% Smallest separation tested at which the method resolves >= 90% of trials.
% '-' if it never does.
[sep, ord] = sort(sep);
i = find(frac(ord) >= 0.9, 1);
if isempty(i)
    txt = '-';
else
    txt = sprintf('%.0f', sep(i));
end
end
