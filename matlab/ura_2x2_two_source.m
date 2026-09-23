%% 2x2 URA: can it tell two sources apart?
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Reproduces experiments/ura-2x2-two-source.md and tightens its rule.
%
% Two equal-power INDEPENDENT sources, walked apart, 20 dB SNR. Three
% layouts:
%
%   A. same elevation (0), different azimuth       <- the old test
%   B. different azimuth AND different elevation (diagonal)
%   C. different azimuth AND elevation, but lined up in the same COLUMN
%      of the grid, i.e. the same cos(el)*sin(az)
%
% The old write-up said "sources must differ in both azimuth and
% elevation". Layout C differs in both and still fails. The exact rule is
% about the two grid axes: the phase along y depends on cos(el)*sin(az) and
% the phase along z on sin(el). Two elements per axis can only separate
% one value per axis, so the two sources must differ in BOTH of those.
%
% Output:  experiments/ura-2x2-two-source.csv
%          results/ura2x2_two_source_resolution.png
%          results/ura2x2_two_source_music_maps.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
seps     = [10 20 30 40 50 60 80 100];   % [deg] separation parameter
snr_db   = 20;
n_trials = 100;                           % old run used 50
grid_deg = 0.5;
methods  = {'beamscan', 'mvdr', 'music'};
rng(3);

%% Layouts: each returns [az1 el1; az2 el2] for a separation s
layouts = struct( ...
  'name', {'A same elevation', 'B diagonal', 'C same grid column'}, ...
  'src',  {@(s) [-s/2 0; s/2 0], ...
           @(s) [-s/2 -s/2; s/2 s/2], ...
           @(s) column_pair(s)});

prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

%% Run
rows = {};
fprintf('Two independent sources, SNR %d dB, %d trials per point\n', snr_db, n_trials);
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
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-two-source.csv'));

%% Plot 1: resolved fraction vs separation, MUSIC
fig1 = figure('Name', '2x2 two-source resolution', 'Color', 'w');
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
markers = {'-o', '-s', '-^'};
for L = 1:numel(layouts)
    k = strcmp(T.layout, layouts(L).name);
    plot(T.true_sep_deg(k), T.resolved_music(k), markers{L}, 'LineWidth', 1.4); hold on;
end
grid on; ylim([-0.05 1.05]);
xlabel('true angle between the two sources (deg)'); ylabel('fraction of trials resolved');
title(sprintf('2x2 URA, MUSIC, two sources, SNR %d dB', snr_db));
legend({layouts.name}, 'Location', 'east');
exportgraphics(fig1, fullfile(repo, 'results', 'ura2x2_two_source_resolution.png'), 'Resolution', 200);

%% Plot 2: WHY. One MUSIC map per layout at s = 40
% Layout A and C turn into a ridge: a whole line of directions that look
% equally like a source, so there is no pair of peaks to pick.
fig2 = figure('Name', 'Why same-axis sources merge', 'Color', 'w', 'Position', [100 100 1300 400]);
theme(fig2, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig2, 1, 3, 'TileSpacing', 'compact');
rng(4);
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
title(tl, 'MUSIC maps, true sources circled. A ridge means the two cannot be told apart.');
exportgraphics(fig2, fullfile(repo, 'results', 'ura2x2_two_source_music_maps.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-2x2-two-source.csv and two plots in results/\n');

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
