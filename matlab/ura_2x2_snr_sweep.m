%% 2x2 URA: SNR sweep, source fixed at azimuth 30, elevation 20
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Reproduces experiments/ura-2x2-sweeps.md (SNR sweep): how accuracy falls
% as the signal gets weaker, and where the array stops working altogether.
% Compares against the 4-element line from experiments/snr-sweep-30deg.csv.
%
% A trial is a "gross failure" if the estimate is more than 5 deg away from
% the source, measured as the true angle between the two directions. That
% means the peak landed somewhere else entirely, not just a bit off.
%
% Output:  experiments/ura-2x2-snr-sweep.csv
%          results/ura2x2_vs_ula_snr_sweep.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
snr_list = -10:5:30;    % [dB]
az_true  = 30;          % [deg]
el_true  = 20;          % [deg]
n_trials = 300;         % old 2x2 run used 100; the ULA sweep used 300
grid_deg = 0.5;
rng(2);

%% Run
prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rows = cell(numel(snr_list), 1);
fprintf('SNR sweep: source az %d el %d, %d trials per point, MUSIC\n\n', ...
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
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-snr-sweep.csv'));

%% Compare with the 4-element line
U = readtable(fullfile(repo, 'experiments', 'snr-sweep-30deg.csv'));
U_fails_pct = 100 * U.fails_music ./ U.n_trials;

fig = figure('Name', '2x2 vs line: SNR sweep', 'Color', 'w', 'Position', [100 100 1000 400]);
theme(fig, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');

ax = nexttile(tl);
semilogy(ax, T.snr_db, T.rmse_az_deg, '-o', 'LineWidth', 1.4); hold(ax, 'on');
semilogy(ax, U.snr_db, U.rmse_music_deg, '-s', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'SNR per element (dB)'); ylabel(ax, 'azimuth RMSE (deg)');
title(ax, 'Accuracy');
legend(ax, '2x2 URA', '4 element ULA', 'Location', 'northeast');

ax = nexttile(tl);
plot(ax, T.snr_db, T.fails_pct, '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, U.snr_db, U_fails_pct, '-s', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'SNR per element (dB)'); ylabel(ax, 'trials off by > 5 deg (%)');
title(ax, 'Breakdown');
legend(ax, '2x2 URA', '4 element ULA', 'Location', 'northeast');

title(tl, sprintf('Source at az %d el %d, MUSIC, %d trials per point', az_true, el_true, n_trials));
exportgraphics(fig, fullfile(repo, 'results', 'ura2x2_vs_ula_snr_sweep.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-2x2-snr-sweep.csv and results/ura2x2_vs_ula_snr_sweep.png\n');
