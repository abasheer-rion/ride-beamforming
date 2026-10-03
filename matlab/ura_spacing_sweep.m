%% Element spacing sweep: lambda/4 to lambda, on the 2x2 and the 4x4
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% We use d = lambda/2 (25.844 mm). This shows what happens on either side.
%
%   wider than lambda/2   the phase between neighbours can pass 180 deg and
%                         wrap, so grating lobes appear and one source gives
%                         several equally good answers (see
%                         ura_2x2_grating_lobes.m)
%   narrower than lambda/2  no ambiguity, but the array is physically smaller,
%                         so the beam is wider and the angle error grows
%
% Spacings: 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0 wavelengths.
%
% Part 1, beam patterns (azimuth cut at el 0):
%   - 3 dB beamwidth of a broadside beam
%   - worst response outside the main lobe for a beam steered to az 30.
%     A grating lobe reaches 0 dB once d > lambda / (1 + sin 30) = 0.667.
% Part 2, direction finding (MUSIC, one source at az 30.27, el 20.13):
%   - RMSE of the true pointing error, and % of trials off by > 5 deg
%   - 2x2 at 20 dB and 0 dB SNR, 4x4 at 20 dB
%   - prediction for d <= lambda/2: error scales as 1/d (the accuracy
%     formula: error ~ 1 / spread, and spread is proportional to d)
%
% Why the odd source angle and the multi-peak search: a first version used a
% source exactly on the 0.5 deg search grid (az 30, el 20) and kept only the
% tallest GRID point. Above lambda/2 the source has look-alike copies of
% exactly equal height, but they fall between grid points, so on the sharp
% 4x4 the on-grid true peak always won: 0% failures despite full grating
% lobes, which is impossible. Fixed by (1) putting the source off the grid and
% (2) zooming in on the 4 tallest candidates and keeping whichever is really
% highest, so the grid no longer decides between equal peaks.
%
% Not modelled: mutual coupling between elements, which gets much stronger
% below lambda/2, and the physical size of real antennas (a 5.8 GHz patch is
% wider than lambda/4 = 12.9 mm, so the closest spacings are not buildable).
%
% Output:  experiments/ura-spacing-sweep.csv
%          results/ura_spacing_patterns.png
%          results/ura_spacing_doa.png
%
% Runtime: about 10 minutes (mostly the 4x4 direction-finding trials).

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
d_list    = 0.25:0.125:1.0;     % spacing in wavelengths
steer_az  = 30;                 % [deg] for the grating lobe check
az_true   = 30.27;  el_true = 20.13;  % [deg] source, deliberately off the search grid
grid_deg  = 0.5;
trials_2x2 = 300;
trials_4x4 = 100;
rng(31);

prm    = ride_params();
arrays = struct('name', {'2x2', '4x4'}, 'n', {2, 4});
cut    = -90:0.01:90;
rows   = {};

%% Part 1: beam patterns
G = zeros(numel(arrays), numel(d_list), numel(cut));     % steered to 30, for the plot
fprintf('--- Beam patterns vs spacing ---\n');
fprintf('array  d/lambda  d (mm)   3dB width (broadside)   worst leakage steered to %d\n', steer_az);
for a = 1:numel(arrays)
    for k = 1:numel(d_list)
        pos = ura_positions(arrays(a).n, arrays(a).n, d_list(k) * prm.lambda);
        N   = size(pos, 2);
        A_cut = ura_steering(pos, prm.lambda, cut, zeros(size(cut)));

        w0 = ura_steering(pos, prm.lambda, 0, 0) / N;          % broadside
        g0 = 20*log10(abs(w0' * A_cut) / max(abs(w0' * A_cut)));
        bw = beamwidth_3db(cut, g0, 0);

        w30 = ura_steering(pos, prm.lambda, steer_az, 0) / N;  % steered to 30
        g30 = 20*log10(abs(w30' * A_cut) / max(abs(w30' * A_cut)));
        G(a, k, :) = g30;
        [worst, worst_az] = worst_outside_main(cut, g30, steer_az);

        if isnan(bw), bw_txt = '> 180 (never drops 3 dB)'; else, bw_txt = sprintf('%6.1f deg', bw); end
        fprintf('  %s     %5.3f   %6.2f    %-24s %7.2f dB at %+5.1f\n', arrays(a).name, ...
                d_list(k), d_list(k)*prm.lambda*1e3, bw_txt, worst, worst_az);
        rows(end+1, :) = {arrays(a).name, d_list(k), d_list(k)*prm.lambda*1e3, bw, worst, worst_az, ...
                          NaN, NaN, NaN, NaN, NaN, NaN}; %#ok<SAGROW>
    end
end

%% Part 2: direction finding vs spacing
fprintf('\n--- Direction finding vs spacing (source az %.2f, el %.2f) ---\n', az_true, el_true);
fprintf('array  d/lambda   SNR   RMSE (deg)   fails > 5 deg\n');
r = 0;
for a = 1:numel(arrays)
    for k = 1:numel(d_list)
        r   = r + 1;
        pos = ura_positions(arrays(a).n, arrays(a).n, d_list(k) * prm.lambda);
        scan = make_scan_grid(pos, prm.lambda, grid_deg);
        if arrays(a).n == 2, snrs = [20 0]; nt = trials_2x2; else, snrs = 20; nt = trials_4x4; end
        for s = 1:numel(snrs)
            o = trials_best_of_peaks(pos, prm, scan, az_true, el_true, snrs(s), nt, 4);
            fprintf('  %s     %5.3f   %+3d    %9.3f      %5.1f%%\n', arrays(a).name, d_list(k), ...
                    snrs(s), o.rmse_angle_fine, o.fails_pct);
            col = 7 + 3*(s-1);
            rows{r, col}   = snrs(s);
            rows{r, col+1} = o.rmse_angle_fine;
            rows{r, col+2} = o.fails_pct;
        end
    end
end

T = cell2table(rows, 'VariableNames', {'array', 'd_over_lambda', 'd_mm', ...
    'beamwidth_3db_deg', 'worst_leakage_steered30_db', 'worst_leakage_az_deg', ...
    'snr_a_db', 'rmse_angle_a_deg', 'fails_a_pct', 'snr_b_db', 'rmse_angle_b_deg', 'fails_b_pct'});
writetable(T, fullfile(repo, 'experiments', 'ura-spacing-sweep.csv'));

%% Plot 1: steered patterns for a few spacings
show = [1 3 5 7];                % lambda/4, lambda/2, 3 lambda/4, lambda
fig1 = figure('Name', 'Spacing: patterns', 'Color', 'w', 'Position', [100 100 1200 450]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
for a = 1:numel(arrays)
    ax = nexttile(tl);
    plot(ax, cut, squeeze(G(a, show, :)).', 'LineWidth', 1.4);
    grid(ax, 'on'); xlim(ax, [-90 90]); ylim(ax, [-40 2]);
    xline(ax, steer_az, 'k--', 'steered here', 'LabelOrientation', 'horizontal');
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'array response (dB)');
    title(ax, sprintf('%s, beam steered to az %d', arrays(a).name, steer_az));
    legend(ax, compose('d = %.3g \\lambda', d_list(show)), 'Location', 'south');
end
title(tl, 'Too wide: grating lobes appear.  Too narrow: the beam spreads out.');
exportgraphics(fig1, fullfile(repo, 'results', 'ura_spacing_patterns.png'), 'Resolution', 200);

%% Plot 2: beamwidth, leakage and direction-finding error vs spacing
is2 = strcmp(T.array, '2x2');  is4 = strcmp(T.array, '4x4');
fig2 = figure('Name', 'Spacing: metrics', 'Color', 'w', 'Position', [100 100 1300 420]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, 3, 'TileSpacing', 'compact');

ax = nexttile(tl);
plot(ax, T.d_over_lambda(is2), T.beamwidth_3db_deg(is2), '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, T.d_over_lambda(is4), T.beamwidth_3db_deg(is4), '-s', 'LineWidth', 1.4);
xline(ax, 0.5, 'k:', '\lambda/2');
grid(ax, 'on'); xlabel(ax, 'spacing d / \lambda'); ylabel(ax, '3 dB beamwidth (deg)');
title(ax, 'Beam width (broadside)'); legend(ax, '2x2', '4x4', 'Location', 'northeast');

ax = nexttile(tl);
plot(ax, T.d_over_lambda(is2), T.worst_leakage_steered30_db(is2), '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, T.d_over_lambda(is4), T.worst_leakage_steered30_db(is4), '-s', 'LineWidth', 1.4);
xline(ax, 0.5, 'k:', '\lambda/2');  xline(ax, 1/(1 + sind(steer_az)), 'k--', 'grating limit');
grid(ax, 'on'); ylim(ax, [-35 2]);
xlabel(ax, 'spacing d / \lambda'); ylabel(ax, 'worst leakage outside main lobe (dB)');
title(ax, sprintf('Steered to az %d', steer_az)); legend(ax, '2x2', '4x4', 'Location', 'southeast');

ax = nexttile(tl);
semilogy(ax, T.d_over_lambda(is2), T.rmse_angle_a_deg(is2), '-o', 'LineWidth', 1.4); hold(ax, 'on');
semilogy(ax, T.d_over_lambda(is2), T.rmse_angle_b_deg(is2), '-^', 'LineWidth', 1.4);
semilogy(ax, T.d_over_lambda(is4), T.rmse_angle_a_deg(is4), '-s', 'LineWidth', 1.4);
ref = T.rmse_angle_a_deg(is2 & T.d_over_lambda == 0.5);
dd  = 0.25:0.05:0.5;
semilogy(ax, dd, ref * 0.5 ./ dd, 'k--', 'LineWidth', 1.1);
xline(ax, 0.5, 'k:', '\lambda/2');
grid(ax, 'on'); xlabel(ax, 'spacing d / \lambda'); ylabel(ax, 'pointing error RMSE (deg)');
title(ax, 'Direction finding (MUSIC)');
legend(ax, '2x2, 20 dB', '2x2, 0 dB', '4x4, 20 dB', 'predicted 1/d (2x2, 20 dB)', 'Location', 'north');

title(tl, 'Element spacing from \lambda/4 to \lambda: \lambda/2 is the widest spacing without ambiguity');
exportgraphics(fig2, fullfile(repo, 'results', 'ura_spacing_doa.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-spacing-sweep.csv and two plots in results/\n');

%% ------------------------------------------------------------------------
function out = trials_best_of_peaks(pos, prm, scan, az, el, snr_db, n_trials, n_cand)
% Like lib/single_source_trials, but zooms in on the n_cand tallest grid
% peaks and keeps whichever is really highest after zooming. With grating
% lobes the true peak and its copies are equally tall, so this lets noise,
% not the grid, decide between them, which is what real hardware would see.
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
out.rmse_angle_fine = sqrt(mean(err.^2));
out.fails_pct       = 100 * mean(err > 5);
end

function bw = beamwidth_3db(ang, g_dB, steer)
% 3 dB beamwidth of the lobe at the steering angle. NaN if the response
% never drops 3 dB on one side (a very wide beam at small spacing).
[~, ipk] = min(abs(ang - steer));
lo = find(g_dB(1:ipk) < -3, 1, 'last');
hi = ipk - 1 + find(g_dB(ipk:end) < -3, 1, 'first');
if isempty(lo) || isempty(hi)
    bw = NaN;
    return;
end
a_lo = interp1(g_dB(lo:lo+1), ang(lo:lo+1), -3);
a_hi = interp1(g_dB(hi-1:hi), ang(hi-1:hi), -3);
bw = a_hi - a_lo;
end

function [worst, worst_az] = worst_outside_main(ang, g_dB, steer)
% Highest response outside the main lobe (main lobe = from the peak down to
% the first null each side). Includes responses still rising at +/-90 deg,
% which is how a grating lobe first shows up.
[~, ipk] = min(abs(ang - steer));
n_lo = ipk;  while n_lo > 1          && g_dB(n_lo-1) <= g_dB(n_lo), n_lo = n_lo - 1; end
n_hi = ipk;  while n_hi < numel(g_dB) && g_dB(n_hi+1) <= g_dB(n_hi), n_hi = n_hi + 1; end
outside = [1:n_lo-1, n_hi+1:numel(g_dB)];
if isempty(outside)
    worst = NaN;  worst_az = NaN;
    return;
end
[worst, k] = max(g_dB(outside));
worst_az = ang(outside(k));
end
