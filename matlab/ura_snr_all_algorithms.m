%% Common SNR sweep: all three arrays and all three direction estimators
% Ayan Basheer, RIDE Fall 2026
%
% The original ULA sweep tested beamscan, MVDR and MUSIC from -10 to +30 dB.
% The original 2x2 and 4x4 sweeps tested MUSIC only. This adds one paired,
% reproducible comparison over the same -25:+5:+30 dB range for all arrays.
% For each array/SNR/trial, all three algorithms score the SAME noisy data.
%
% Arrays: 4-element ULA, 2x2 URA, 4x4 URA. URAs use az=30, el=20 deg.
% The ULA uses the equivalent broadside angle with the same phase gradient
% along its line: asin(cos(20 deg)*sin(30 deg)).
% K=200 snapshots, 300 trials/point, 0.5 deg scan grid, MUSIC assumes 1 source.
% Gross failure = estimated direction more than 5 deg from truth.
%
% Output: experiments/snr-all-arrays-all-algorithms.csv
%         results/snr-all-arrays-all-algorithms.png

close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

prm = ride_params();
prm.K = 200;
snr_list = -25:5:30;
n_trials = 300;
grid_deg = 0.5;
methods = {'beamscan', 'mvdr', 'music'};
method_labels = {'Beamscan', 'MVDR', 'MUSIC'};
arrays = struct('name', {'ULA', '2x2', '4x4'}, 'n', {1, 2, 4});
az_true = 30;
el_true = 20;
theta_ula = asind(cosd(el_true) * sind(az_true));
rng(20261016, 'twister');

rows = cell(numel(arrays) * numel(snr_list) * numel(methods), 7);
row = 0;
all_stats = cell(numel(arrays), 1);

for ai = 1:numel(arrays)
    if arrays(ai).n == 1
        pos = ura_positions(4, 1, prm.d);
        scan_angle = -90:grid_deg:90;
        A_scan = ura_steering(pos, prm.lambda, scan_angle, zeros(size(scan_angle)));
        a_true = ura_steering(pos, prm.lambda, theta_ula, 0);
        true_az = theta_ula;
        true_el = 0;
        scan = [];
    else
        pos = ura_positions(arrays(ai).n, arrays(ai).n, prm.d);
        scan = make_scan_grid(pos, prm.lambda, grid_deg);
        A_scan = scan.A;
        a_true = ura_steering(pos, prm.lambda, az_true, el_true);
        true_az = az_true;
        true_el = el_true;
    end

    stats = zeros(numel(snr_list), numel(methods), 2); % RMSE, gross failures %
    fprintf('\n%s array: %d SNR points x %d trials; source (%0.2f, %0.2f)\n', ...
        arrays(ai).name, numel(snr_list), n_trials, true_az, true_el);

    for si = 1:numel(snr_list)
        errs = zeros(n_trials, numel(methods));
        for t = 1:n_trials
            X = simulate_array_data(a_true, prm.K, snr_list(si));
            R = (X * X') / prm.K;
            for mi = 1:numel(methods)
                P = doa_spectrum(R, A_scan, methods{mi}, 1);
                [~, k] = max(P);
                if arrays(ai).n == 1
                    az_hat = scan_angle(k);
                    err = abs(az_hat - true_az);
                else
                    [r, c] = ind2sub(scan.size, k);
                    az_hat = scan.az(c);
                    el_hat = scan.el(r);
                    err = angular_error(az_hat, el_hat, true_az, true_el);
                end
                errs(t, mi) = err;
            end
        end

        for mi = 1:numel(methods)
            rmse = sqrt(mean(errs(:, mi).^2));
            n_fail = sum(errs(:, mi) > 5);
            fail_pct = 100 * n_fail / n_trials;
            stats(si, mi, :) = [rmse, fail_pct];
            row = row + 1;
            rows(row, :) = {arrays(ai).name, snr_list(si), methods{mi}, ...
                n_trials, rmse, n_fail, fail_pct};
            fprintf('  %3d dB  %-8s  RMSE %7.3f deg  gross misses %3d/%d (%5.1f%%)\n', ...
                snr_list(si), methods{mi}, rmse, n_fail, n_trials, fail_pct);
        end
    end
    all_stats{ai} = stats;
end

T = cell2table(rows, 'VariableNames', ...
    {'array', 'snr_db', 'algorithm', 'n_trials', 'rmse_deg', 'gross_failures', 'gross_fail_pct'});
writetable(T, fullfile(repo, 'experiments', 'snr-all-arrays-all-algorithms.csv'));

fig = figure('Name', 'Common SNR sweep: arrays and algorithms', ...
    'Color', 'w', 'Position', [60 60 1200 1050]);
theme(fig, 'light');
tl = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for ai = 1:numel(arrays)
    stats = all_stats{ai};
    ax = nexttile(tl, 2*ai - 1); hold(ax, 'on');
    for mi = 1:numel(methods)
        plot(ax, snr_list, stats(:, mi, 1), '-o', 'LineWidth', 1.3, ...
            'DisplayName', method_labels{mi});
    end
    grid(ax, 'on'); xlabel(ax, 'SNR (dB)'); ylabel(ax, 'Direction RMSE (deg)');
    title(ax, sprintf('%s: angle error', arrays(ai).name));
    if ai == 1, legend(ax, 'Location', 'southwest'); end

    ax = nexttile(tl, 2*ai); hold(ax, 'on');
    for mi = 1:numel(methods)
        plot(ax, snr_list, stats(:, mi, 2), '-o', 'LineWidth', 1.3, ...
            'DisplayName', method_labels{mi});
    end
    grid(ax, 'on'); xlabel(ax, 'SNR (dB)'); ylabel(ax, 'Trials >5° wrong (%)');
    ylim(ax, [0 100]); title(ax, sprintf('%s: gross misses', arrays(ai).name));
end
title(tl, sprintf('Same SNR points and trials; 200 snapshots, %d trials per point', n_trials));
exportgraphics(fig, fullfile(repo, 'results', 'snr-all-arrays-all-algorithms.png'), 'Resolution', 200);
fprintf('\nSaved experiments/snr-all-arrays-all-algorithms.csv and results/snr-all-arrays-all-algorithms.png\n');
