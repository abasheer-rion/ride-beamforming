%% 4x4 URA: SNR sweep, source fixed at azimuth 30, elevation 20, vs the 2x2
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Same test as ura_2x2_snr_sweep.m, on a 4x4 grid (16 elements, same
% 25.844 mm spacing). Compared against the 2x2 and the 4-element line.
%
% Predictions before running. At good SNR the error goes as
%     1 / ( sqrt(elements x snapshots x SNR) x spread x cos(angle) )
% where spread is the RMS distance of the elements from the centre along
% the axis (2x2: 0.5 d, 4x4: sqrt(1.25) d = 1.12 d). So:
%   - above breakdown, error = 2x2 error / 4.47 (sqrt(16/4) x spread 2.24)
%   - breakdown (gross failures) moves to a much lower SNR than the 2x2,
%     because 16 elements collect 4x the signal (+6 dB), and the wider
%     spread makes false peaks less likely. So the sweep goes down to -25 dB.
%
% A trial is a "gross failure" if the estimate is more than 5 deg away from
% the source (true angle between the two directions).
%
% Output:  experiments/ura-4x4-snr-sweep.csv
%          results/ura4x4_vs_2x2_snr_sweep.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
snr_list = -25:5:30;    % [dB] lower than the 2x2 sweep, to find where the 4x4 breaks
az_true  = 30;          % [deg]
el_true  = 20;          % [deg]
n_trials = 300;
grid_deg = 0.5;
rng(12);

%% Run
prm  = ride_params();
pos  = ura_positions(4, 4, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rows = cell(numel(snr_list), 1);
fprintf('4x4 SNR sweep: source az %d el %d, %d trials per point, MUSIC\n\n', ...
        az_true, el_true, n_trials);
fprintf('          ---- 0.5 deg grid ----   ------- zoomed in -------\n');
fprintf('  SNR     RMSE az   RMSE el        RMSE az   RMSE el   angle   fails\n');
for k = 1:numel(snr_list)
    o = single_source_trials(pos, prm, scan, az_true, el_true, snr_list(k), n_trials);
    fprintf('  %+4d     %6.3f    %6.3f        %6.3f    %6.3f   %6.3f   %4.1f%%\n', ...
            snr_list(k), o.rmse_az_coarse, o.rmse_el_coarse, ...
            o.rmse_az_fine, o.rmse_el_fine, o.rmse_angle_fine, o.fails_pct);
    rows{k} = [snr_list(k), az_true, el_true, n_trials, o.rmse_az_coarse, o.rmse_el_coarse, ...
               o.rmse_az_fine, o.rmse_el_fine, o.rmse_angle_fine, o.fails_pct];
end

%% Save the numbers
T = array2table(vertcat(rows{:}), 'VariableNames', ...
    {'snr_db', 'az_deg', 'el_deg', 'n_trials', 'rmse_az_grid_deg', 'rmse_el_grid_deg', ...
     'rmse_az_deg', 'rmse_el_deg', 'rmse_angle_deg', 'fails_pct'});
writetable(T, fullfile(repo, 'experiments', 'ura-4x4-snr-sweep.csv'));

%% Compare with the 2x2 and the 4-element line
S = readtable(fullfile(repo, 'experiments', 'ura-2x2-snr-sweep.csv'));
U = readtable(fullfile(repo, 'experiments', 'snr-sweep-30deg.csv'));
U_fails_pct = 100 * U.fails_music ./ U.n_trials;
gain = sqrt(16/4) * sqrt(1.25/0.25);   % 4.47, predicted 4x4 improvement over the 2x2

fprintf('\n  SNR    az RMSE: 2x2    4x4  (predicted)   fails: 2x2    4x4\n');
for k = 1:numel(snr_list)
    j = find(S.snr_db == snr_list(k));
    if isempty(j)
        fprintf('  %+4d          --   %6.3f                        --  %5.1f%%\n', ...
                snr_list(k), T.rmse_az_deg(k), T.fails_pct(k));
    else
        fprintf('  %+4d      %6.3f   %6.3f  (%6.3f)        %5.1f%%  %5.1f%%\n', snr_list(k), ...
                S.rmse_az_deg(j), T.rmse_az_deg(k), S.rmse_az_deg(j)/gain, ...
                S.fails_pct(j), T.fails_pct(k));
    end
end

fig = figure('Name', '4x4 vs 2x2 vs line: SNR sweep', 'Color', 'w', 'Position', [100 100 1000 400]);
theme(fig, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');

ax = nexttile(tl);
semilogy(ax, S.snr_db, S.rmse_az_deg, '-o', 'LineWidth', 1.4); hold(ax, 'on');
semilogy(ax, U.snr_db, U.rmse_music_deg, '-s', 'LineWidth', 1.4);
semilogy(ax, T.snr_db, T.rmse_az_deg, '-^', 'LineWidth', 1.4);
semilogy(ax, S.snr_db, S.rmse_az_deg / gain, 'k--', 'LineWidth', 1.2);
grid(ax, 'on'); xlabel(ax, 'SNR per element (dB)'); ylabel(ax, 'azimuth RMSE (deg)');
title(ax, 'Accuracy');
legend(ax, '2x2 URA', '4 element ULA', '4x4 URA', '4x4 predicted (2x2 / 4.47)', ...
       'Location', 'northeast');

ax = nexttile(tl);
plot(ax, S.snr_db, S.fails_pct, '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, U.snr_db, U_fails_pct, '-s', 'LineWidth', 1.4);
plot(ax, T.snr_db, T.fails_pct, '-^', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'SNR per element (dB)'); ylabel(ax, 'trials off by > 5 deg (%)');
title(ax, 'Breakdown');
legend(ax, '2x2 URA', '4 element ULA', '4x4 URA', 'Location', 'northeast');

title(tl, sprintf('Source at az %d el %d, MUSIC, %d trials per point', az_true, el_true, n_trials));
exportgraphics(fig, fullfile(repo, 'results', 'ura4x4_vs_2x2_snr_sweep.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-4x4-snr-sweep.csv and results/ura4x4_vs_2x2_snr_sweep.png\n');
