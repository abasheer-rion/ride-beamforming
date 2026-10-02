%% Snapshot count versus direction-finding accuracy
clear; close all;

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Keep these conditions fixed
az_true = 30;
el_true = 20;
snr_db = 0;
n_trials = 20;       % First run; use 300 for the final experiment
grid_deg = 0.5;

% This is the variable we change
snapshot_counts = [20 50 100 200 500];

%% Set up the array
prm = ride_params();
pos = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rmse_angle = zeros(numel(snapshot_counts), 1);
fails_pct = zeros(numel(snapshot_counts), 1);

%% Run the experiment
for k = 1:numel(snapshot_counts)
    prm.K = snapshot_counts(k);
    rng(21 + k);    % Reproducible noise for each setting

    fprintf('Testing %d snapshots...\n', prm.K);

    out = single_source_trials(pos, prm, scan, ...
        az_true, el_true, snr_db, n_trials);

    rmse_angle(k) = out.rmse_angle_fine;
    fails_pct(k) = out.fails_pct;

    fprintf('RMSE: %.3f degrees; coarse-search failures: %.1f%%\n\n', ...
        rmse_angle(k), fails_pct(k));
end

%% Save results under new filenames
T = table(snapshot_counts(:), rmse_angle, fails_pct, ...
    'VariableNames', {'snapshots', 'rmse_angle_deg', ...
                     'coarse_failures_pct'});

disp(T);

experiment_dir = fullfile(repo, 'experiments');
result_dir = fullfile(repo, 'results');
if ~isfolder(experiment_dir), mkdir(experiment_dir); end
if ~isfolder(result_dir), mkdir(result_dir); end

writetable(T, fullfile(experiment_dir, ...
    'ura-2x2-snapshot-sweep.csv'));

%% Plot both measurements
fig = figure('Color', 'w');
tiledlayout(2, 1);

nexttile;
plot(snapshot_counts, rmse_angle, '-o', 'LineWidth', 1.4);
grid on;
xlabel('Snapshots per trial');
ylabel('Direction RMSE (degrees)');
title(sprintf('2x2 MUSIC: SNR %d dB, %d trials per setting', ...
    snr_db, n_trials));

nexttile;
plot(snapshot_counts, fails_pct, '-s', 'LineWidth', 1.4);
grid on;
xlabel('Snapshots per trial');
ylabel('Coarse-search failures (%)');
title('Estimates more than 5 degrees from the true direction');

exportgraphics(fig, fullfile(result_dir, ...
    'ura2x2_snapshot_sweep.png'), 'Resolution', 200);
