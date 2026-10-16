%% Spacing tolerance: 0.40 lambda to 0.60 lambda in 0.02 lambda steps
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Zooms in on the spacing window around our design value, d = lambda/2
% (25.844 mm). One step of 0.02 lambda is 1.03 mm at 5.8 GHz. Two questions:
%
% Part A, choosing a spacing in this window (the software knows the true d):
%   - worst leakage outside the main lobe when steered to 30, 45 and 60 deg.
%     A grating lobe enters once d > lambda / (1 + sin(steer)):
%     0.667 lambda at 30, 0.586 at 45, 0.536 at 60 deg
%   - 2x2 MUSIC accuracy and failure rate for a source at az 30 and one at
%     az 60 (20 dB SNR). Above ~0.54 lambda the az 60 source has an equally
%     tall look-alike, so it should start failing.
%
% Part B, a manufacturing error (the board is built at d_actual, but the
%   software still assumes lambda/2): the estimate is biased, by
%       sin(az_est) = (d_actual / d_assumed) * sin(az_true)
%   checked here against MUSIC on the noise-free covariance. The bias grows
%   toward the edges, which is what sets how tightly the spacing (and the
%   beacon frequency, since only d/lambda matters) must be held.
%
% Same off-grid sources and 4-candidate peak search as ura_spacing_sweep.m,
% so the search grid never decides between equally tall peaks.
%
% Output:  experiments/ura-spacing-tolerance.csv
%          experiments/ura-spacing-mismatch.csv
%          results/ura_spacing_tolerance.png
%          results/ura_spacing_mismatch.png
%
% Runtime: about 2 minutes.

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
d_list    = round(0.40:0.02:0.60, 2);   % spacing in wavelengths
steers    = [30 45 60];                 % [deg] steering angles for the leakage check
sources   = [30.27 20.13; 59.83 0.21];  % [az el] deg, off the search grid
snr_db    = 20;
n_trials  = 300;
grid_deg  = 0.5;
d_assumed = 0.5;                        % what the software assumes, in wavelengths
mis_az    = 0:5:60;                     % [deg] true azimuths for the bias check
rng(41);

prm = ride_params();
cut = -90:0.01:90;

%% Part A1: leakage vs spacing and steering angle
fprintf('--- Worst leakage outside the main lobe (dB), azimuth cut ---\n');
fprintf('                 steer:  %s\n', sprintf('%7d', steers));
leak = zeros(2, numel(d_list), numel(steers));
for a = 1:2
    n = 2*a;                                  % 2x2, then 4x4
    for k = 1:numel(d_list)
        pos   = ura_positions(n, n, d_list(k) * prm.lambda);
        A_cut = ura_steering(pos, prm.lambda, cut, zeros(size(cut)));
        for s = 1:numel(steers)
            w = ura_steering(pos, prm.lambda, steers(s), 0) / size(pos, 2);
            g = 20*log10(abs(w' * A_cut) / max(abs(w' * A_cut)));
            leak(a, k, s) = worst_outside_main(cut, g, steers(s));
        end
        fprintf('  %dx%d  d = %.2f lambda (%5.2f mm): %s\n', n, n, d_list(k), ...
                d_list(k)*prm.lambda*1e3, sprintf('%7.2f', squeeze(leak(a, k, :))));
    end
end
fprintf('Grating lobe onset, lambda/(1 + sin steer): %s\n', ...
        sprintf('%.3f  ', 1 ./ (1 + sind(steers))));

%% Part A2: 2x2 direction finding vs spacing, two sources
fprintf('\n--- 2x2 MUSIC vs spacing, %d dB SNR, %d trials ---\n', snr_db, n_trials);
fprintf('  d/lambda   source az %.0f: RMSE / fails     source az %.0f: RMSE / fails\n', ...
        sources(1,1), sources(2,1));
rmse = zeros(numel(d_list), 2);  fails = zeros(numel(d_list), 2);
for k = 1:numel(d_list)
    pos  = ura_positions(2, 2, d_list(k) * prm.lambda);
    scan = make_scan_grid(pos, prm.lambda, grid_deg);
    for s = 1:2
        o = trials_best_of_peaks(pos, prm, scan, sources(s,1), sources(s,2), snr_db, n_trials, 4);
        rmse(k, s) = o.rmse;  fails(k, s) = o.fails_pct;
    end
    fprintf('    %.2f        %7.3f deg / %5.1f%%           %7.3f deg / %5.1f%%\n', ...
            d_list(k), rmse(k,1), fails(k,1), rmse(k,2), fails(k,2));
end

TA = table(d_list(:), d_list(:)*prm.lambda*1e3, ...
           squeeze(leak(1,:,1)).', squeeze(leak(1,:,2)).', squeeze(leak(1,:,3)).', ...
           squeeze(leak(2,:,1)).', squeeze(leak(2,:,2)).', squeeze(leak(2,:,3)).', ...
           rmse(:,1), fails(:,1), rmse(:,2), fails(:,2), ...
           'VariableNames', {'d_over_lambda', 'd_mm', ...
           'leak_2x2_steer30_db', 'leak_2x2_steer45_db', 'leak_2x2_steer60_db', ...
           'leak_4x4_steer30_db', 'leak_4x4_steer45_db', 'leak_4x4_steer60_db', ...
           'rmse_az30_deg', 'fails_az30_pct', 'rmse_az60_deg', 'fails_az60_pct'});
writetable(TA, fullfile(repo, 'experiments', 'ura-spacing-tolerance.csv'));

%% Part B: spacing built wrong, software assumes lambda/2
% Data from the array as built; search with the array the software thinks it
% has. Noise-free covariance, so this is the pure bias.
pos0  = ura_positions(2, 2, d_assumed * prm.lambda);
scan0 = make_scan_grid(pos0, prm.lambda, grid_deg);
f_of  = @(R) @(aa, ee) doa_spectrum(R, ura_steering(pos0, prm.lambda, aa, ee), 'music', 1);
bias_sim  = nan(numel(d_list), numel(mis_az));
bias_form = nan(numel(d_list), numel(mis_az));
for k = 1:numel(d_list)
    posA = ura_positions(2, 2, d_list(k) * prm.lambda);
    for j = 1:numel(mis_az)
        a = ura_steering(posA, prm.lambda, mis_az(j), 0);
        R = a * a' + 1e-2 * eye(4);
        [azc, elc] = scan_peaks(scan0, doa_spectrum(R, scan0.A, 'music', 1), 1);
        [azf, ~]   = refine_peak(f_of(R), azc, elc, scan0.step);
        bias_sim(k, j) = azf - mis_az(j);
        s = d_list(k) / d_assumed * sind(mis_az(j));
        if abs(s) <= 1, bias_form(k, j) = asind(s) - mis_az(j); end
    end
end
fprintf('\n--- Bias when built at d but software assumes lambda/2 (2x2, el 0) ---\n');
fprintf('  d/lambda  (mm error)   bias at az 30   bias at az 45   bias at az 60   (formula at 60)\n');
j30 = find(mis_az == 30);  j45 = find(mis_az == 45);  j60 = find(mis_az == 60);
for k = 1:numel(d_list)
    fprintf('    %.2f    (%+5.2f mm)     %+6.2f deg      %+6.2f deg      %+6.2f deg      (%+6.2f)\n', ...
            d_list(k), (d_list(k) - d_assumed) * prm.lambda * 1e3, ...
            bias_sim(k, j30), bias_sim(k, j45), bias_sim(k, j60), bias_form(k, j60));
end

[DD, AZ] = ndgrid(d_list, mis_az);
TB = table(DD(:), (DD(:) - d_assumed) * prm.lambda * 1e3, AZ(:), bias_sim(:), bias_form(:), ...
           'VariableNames', {'d_actual_over_lambda', 'spacing_error_mm', 'az_true_deg', ...
                             'bias_music_deg', 'bias_formula_deg'});
writetable(TB, fullfile(repo, 'experiments', 'ura-spacing-mismatch.csv'));

%% Plot 1: leakage and direction finding vs spacing
fig1 = figure('Name', 'Spacing tolerance', 'Color', 'w', 'Position', [100 100 1300 420]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 3, 'TileSpacing', 'compact');
mk = {'-o', '-s', '-^'};

ax = nexttile(tl);
for s = 1:numel(steers)
    plot(ax, d_list, squeeze(leak(1, :, s)), mk{s}, 'LineWidth', 1.4); hold(ax, 'on');
end
for s = 1:numel(steers)
    xline(ax, 1/(1 + sind(steers(s))), ':', sprintf('%d\\circ limit', steers(s)));
end
grid(ax, 'on'); ylim(ax, [-20 1]);
xlabel(ax, 'spacing d / \lambda'); ylabel(ax, 'worst leakage outside main lobe (dB)');
title(ax, '2x2: grating lobes vs steering angle');
legend(ax, compose('steered to %d\\circ', steers), 'Location', 'southwest');

ax = nexttile(tl);
for s = 1:numel(steers)
    plot(ax, d_list, squeeze(leak(2, :, s)), mk{s}, 'LineWidth', 1.4); hold(ax, 'on');
end
for s = 1:numel(steers)
    xline(ax, 1/(1 + sind(steers(s))), ':', sprintf('%d\\circ limit', steers(s)));
end
grid(ax, 'on'); ylim(ax, [-20 1]);
xlabel(ax, 'spacing d / \lambda'); ylabel(ax, 'worst leakage outside main lobe (dB)');
title(ax, '4x4: grating lobes vs steering angle');
legend(ax, compose('steered to %d\\circ', steers), 'Location', 'southwest');

ax = nexttile(tl);
yyaxis(ax, 'left');
plot(ax, d_list, rmse(:,1), '-o', 'LineWidth', 1.4);
ylabel(ax, sprintf('RMSE, source at az %.0f (deg)', sources(1,1)));
yyaxis(ax, 'right');
plot(ax, d_list, fails(:,2), '-s', 'LineWidth', 1.4);
ylabel(ax, sprintf('%% wrong (> 5 deg), source at az %.0f', sources(2,1)));
xline(ax, 0.5, 'k:', '\lambda/2');
grid(ax, 'on'); xlabel(ax, 'spacing d / \lambda');
title(ax, sprintf('2x2 MUSIC, %d dB SNR', snr_db));
title(tl, 'Spacing tolerance, 0.40 to 0.60 \lambda (one step = 1.03 mm)');
exportgraphics(fig1, fullfile(repo, 'results', 'ura_spacing_tolerance.png'), 'Resolution', 200);

%% Plot 2: bias from a spacing error
fig2 = figure('Name', 'Spacing error bias', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact');
show = find(ismember(d_list, [0.46 0.48 0.52 0.54]));

ax = nexttile(tl);
for k = show
    plot(ax, mis_az, bias_sim(k, :), '-o', 'LineWidth', 1.3); hold(ax, 'on');
end
set(ax, 'ColorOrderIndex', 1);
for k = show
    plot(ax, mis_az, bias_form(k, :), 'k:', 'LineWidth', 1, 'HandleVisibility', 'off');
end
yline(ax, 0, 'k-', 'HandleVisibility', 'off');
grid(ax, 'on'); xlabel(ax, 'true azimuth (deg)'); ylabel(ax, 'estimate minus truth (deg)');
title(ax, 'Bias vs angle (dotted = formula)');
labels = arrayfun(@(k) sprintf('built at %.2f \\lambda (%+.1f mm)', d_list(k), ...
                 (d_list(k) - d_assumed)*prm.lambda*1e3), show, 'UniformOutput', false);
legend(ax, labels, 'Location', 'northwest');

% Where the formula has no solution (|sin| > 1), the source can't be
% represented and the estimate jumps to a copy: shown as a gap, not a point.
valid = ~isnan(bias_form);
mm    = (d_list - d_assumed) * prm.lambda * 1e3;
ax = nexttile(tl);
plot(ax, mm, bias_sim(:, j30) ./ valid(:, j30), '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, mm, bias_sim(:, j45) ./ valid(:, j45), '-s', 'LineWidth', 1.4);
plot(ax, mm, bias_sim(:, j60) ./ valid(:, j60), '-^', 'LineWidth', 1.4);
yline(ax, 1, 'r--');  yline(ax, -1, 'r--', '\pm1 deg', 'LabelHorizontalAlignment', 'left');
grid(ax, 'on'); ylim(ax, [-20 20]);
xlabel(ax, 'spacing error (mm)'); ylabel(ax, 'bias (deg)');
title(ax, {'Bias vs spacing error', 'gap = no valid answer (the source at 60\circ breaks beyond +3 mm)'});
legend(ax, 'source at 30\circ', 'source at 45\circ', 'source at 60\circ', 'Location', 'northwest');
title(tl, 'Board built off lambda/2, software assumes lambda/2: 2x2, noise-free');
exportgraphics(fig2, fullfile(repo, 'results', 'ura_spacing_mismatch.png'), 'Resolution', 200);
fprintf('\nSaved two CSVs in experiments/ and two plots in results/\n');

%% ------------------------------------------------------------------------
function out = trials_best_of_peaks(pos, prm, scan, az, el, snr_db, n_trials, n_cand)
% Zoom in on the n_cand tallest grid peaks and keep the really highest, so
% that noise, not the search grid, decides between equally tall copies.
a   = ura_steering(pos, prm.lambda, az, el);
err = zeros(n_trials, 1);
for t = 1:n_trials
    X = simulate_array_data(a, prm.K, snr_db);
    R = (X * X') / prm.K;
    f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), 'music', 1);
    [azc, elc] = scan_peaks(scan, doa_spectrum(R, scan.A, 'music', 1), n_cand);
    best = -inf;  az_hat = azc(1);  el_hat = elc(1);
    for c = 1:numel(azc)
        [azf, elf] = refine_peak(f, azc(c), elc(c), scan.step);
        v = f(azf, elf);
        if v > best, best = v;  az_hat = azf;  el_hat = elf; end
    end
    err(t) = angular_error(az_hat, el_hat, az, el);
end
out.rmse      = sqrt(mean(err.^2));
out.fails_pct = 100 * mean(err > 5);
end

function worst = worst_outside_main(ang, g_dB, steer)
% Highest response outside the main lobe (from the peak down to the first
% null each side), including responses still rising at +/-90 deg.
[~, ipk] = min(abs(ang - steer));
n_lo = ipk;  while n_lo > 1          && g_dB(n_lo-1) <= g_dB(n_lo), n_lo = n_lo - 1; end
n_hi = ipk;  while n_hi < numel(g_dB) && g_dB(n_hi+1) <= g_dB(n_hi), n_hi = n_hi + 1; end
outside = [1:n_lo-1, n_hi+1:numel(g_dB)];
if isempty(outside), worst = NaN; else, worst = max(g_dB(outside)); end
end
