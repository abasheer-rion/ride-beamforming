%% 2x2 URA: angle sweep, azimuth -60..+60 with elevation held at 20 deg
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Reproduces experiments/ura-2x2-sweeps.md (angle sweep) and fixes its main
% caveat. The old run searched a 0.5 deg grid, so any error under a quarter
% of a degree came out as 0.00 ("grid floored"). This script scores every
% trial twice: once on the 0.5 deg grid, the way the old numbers were made,
% and once after zooming in on the peak (refine_peak), which is the real
% error.
%
% Output:  experiments/ura-2x2-angle-sweep.csv
%          results/ura2x2_angle_sweep_el20_snr20.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings: change these, rerun, compare
az_list  = -60:15:60;   % [deg] source azimuths to test
el_true  = 20;          % [deg] elevation, held fixed
snr_db   = 20;          % [dB]  per element
n_trials = 300;         % old 2x2 run used 50; the ULA sweeps used 200-300
grid_deg = 0.5;         % coarse search grid, same as the old run
rng(1);                 % fixed seed so the numbers repeat

%% Run
prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rows = cell(numel(az_list), 1);
fprintf('Angle sweep: el %d deg, SNR %d dB, %d trials per angle, MUSIC\n\n', ...
        el_true, snr_db, n_trials);
fprintf('          ---- 0.5 deg grid ----   ------- zoomed in -------\n');
fprintf('   az     RMSE az   RMSE el        RMSE az   RMSE el   angle   fails\n');
for k = 1:numel(az_list)
    o = single_source_trials(pos, prm, scan, az_list(k), el_true, snr_db, n_trials);
    fprintf('  %+4d     %6.3f    %6.3f        %6.3f    %6.3f   %6.3f   %4.1f%%\n', ...
            az_list(k), o.rmse_az_coarse, o.rmse_el_coarse, ...
            o.rmse_az_fine, o.rmse_el_fine, o.rmse_angle_fine, o.fails_pct);
    rows{k} = [az_list(k), el_true, snr_db, n_trials, o.rmse_az_coarse, o.rmse_el_coarse, ...
               o.rmse_az_fine, o.rmse_el_fine, o.rmse_angle_fine, o.fails_pct];
end

%% Save the numbers
T = array2table(vertcat(rows{:}), 'VariableNames', ...
    {'az_deg', 'el_deg', 'snr_db', 'n_trials', 'rmse_az_grid_deg', 'rmse_el_grid_deg', ...
     'rmse_az_deg', 'rmse_el_deg', 'rmse_angle_deg', 'fails_pct'});
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-angle-sweep.csv'));

%% Plot
fig = figure('Name', '2x2 angle sweep', 'Color', 'w');
theme(fig, 'light');   % keep plots readable even if MATLAB is in dark mode
plot(T.az_deg, T.rmse_az_deg, '-o', 'LineWidth', 1.4); hold on;
plot(T.az_deg, T.rmse_el_deg, '-s', 'LineWidth', 1.4);
plot(T.az_deg, T.rmse_az_grid_deg, ':o', 'LineWidth', 1.2, 'Color', [0.5 0.5 0.5]);
grid on; xlim([-65 65]);
xlabel('source azimuth (deg)'); ylabel('RMSE (deg)');
title(sprintf('2x2 URA, el %d deg, SNR %d dB, %d trials per point', el_true, snr_db, n_trials));
legend('azimuth error (zoomed in)', 'elevation error (zoomed in)', ...
       'azimuth error on 0.5 deg grid (old method)', 'Location', 'north');
exportgraphics(fig, fullfile(repo, 'results', 'ura2x2_angle_sweep_el20_snr20.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-2x2-angle-sweep.csv and results/ura2x2_angle_sweep_el20_snr20.png\n');
