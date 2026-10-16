%% Beamforming vs MVDR vs MUSIC on our 2x2: where each one wins and where each breaks
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% With one clean source, all three methods give the same answer (the
% worked example in the worklog, A16 step 10, shows why). They differ when
% the conditions get harder. Each part changes one condition, on the 2x2
% we are building:
%
%   1. Resolution: two sources, closer and closer, at three SNRs
%   2. Snapshots:  how few samples each method can live with
%                  (one source, and two sources)
%   3. Correlated sources: from independent to an exact echo, with and
%                  without forward-backward (FB) averaging
%   4. Wrong source count: MUSIC told L = 1, 2 or 3 when there are 2
%   5. Path errors: uncalibrated phase spread between antennas, two sources
%   6. Example spectra: what the three look like on one hard case
%   7. Run time per full-sky scan (2x2, with the 4x4 for reference)
%
% Two-source pairs sit on a DIAGONAL: on a 2x2 two sources must differ both
% left-right and up-down to be separable at all (the two-source rule,
% ura_2x2_two_source.m). "Separation" is the angle between them.
%
% All with four full receivers. The one-detector version is in
% ura_power_only_doa.m.
%
% Output:  experiments/method-comparison-*.csv (five files)
%          results/method_comparison_*.png      (six plots)

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
rng(21);

%% Settings
prm      = ride_params();
n_trials = 100;
methods  = {'beamscan', 'mvdr', 'music'};
names    = {'Beamforming', 'MVDR', 'MUSIC'};
cols     = lines(3);
c0       = [10 5];                     % midpoint of two-source pairs (az, el)

pos  = ura_positions(2, 2, prm.d);   scan = make_scan_grid(pos, prm.lambda, 1.0);
pos4 = ura_positions(4, 4, prm.d);   scan4 = make_scan_grid(pos4, prm.lambda, 1.0);   % run time only
h    = @(sep) sep / (2*sqrt(2));                                       % offset per axis
pair = @(sep) [c0(1) - h(sep), c0(2) - h(sep); c0(1) + h(sep), c0(2) + h(sep)];   % diagonal

%% 1. Resolution vs separation at three SNRs
sep_list = [6 8 10 14 20 30 40 60 80];
snr_list = [0 10 20];
res1 = zeros(numel(snr_list), numel(sep_list), 3);
fprintf('--- 1. 2x2 resolution, two equal sources on a diagonal, %d trials ---\n', n_trials);
for i = 1:numel(snr_list)
    for j = 1:numel(sep_list)
        src = pair(sep_list(j));
        A   = ura_steering(pos, prm.lambda, src(:, 1), src(:, 2));
        res1(i, j, :) = resolve_rate(A, src, pos, scan, prm.K, snr_list(i), n_trials, false, 2);
    end
    fprintf('SNR %2d dB  sep:%s\n', snr_list(i), sprintf('%6d', sep_list));
    for m = 1:3
        fprintf('  %-12s%s\n', names{m}, sprintf('%6.2f', res1(i, :, m)));
    end
end
rows = {};
for i = 1:numel(snr_list), for j = 1:numel(sep_list), for m = 1:3
    rows(end+1, :) = {snr_list(i), sep_list(j), names{m}, res1(i, j, m)}; %#ok<SAGROW>
end, end, end
writetable(cell2table(rows, 'VariableNames', {'snr_db', 'separation_deg', 'method', 'fraction_resolved'}), ...
           fullfile(repo, 'experiments', 'method-comparison-resolution.csv'));

%% 2. Snapshot count
K_list = [4 6 10 20 50 100 200 500 1000];
res2a  = zeros(numel(K_list), 3);   res2b = res2a;
src1   = [30.27 20.13];
a1     = ura_steering(pos, prm.lambda, src1(1), src1(2));
sepB   = 20;
srcB   = pair(sepB);
AB     = ura_steering(pos, prm.lambda, srcB(:, 1), srcB(:, 2));
fprintf('\n--- 2. Snapshots, 2x2, 10 dB: (a) one source, RMSE; (b) two sources %d deg apart, fraction resolved ---\n', sepB);
fprintf('    K   %s | %s\n', sprintf('%10s', names{:}), sprintf('%10s', names{:}));
for j = 1:numel(K_list)
    K = K_list(j);
    e = zeros(n_trials, 3);
    for t = 1:n_trials
        X = simulate_array_data(a1, K, 10);
        R = (X * X') / K;
        for m = 1:3
            e(t, m) = refine_error(R, methods{m}, pos, scan, prm, src1);
        end
    end
    res2a(j, :) = sqrt(mean(e.^2));
    res2b(j, :) = resolve_rate(AB, srcB, pos, scan, K, 10, n_trials, false, 2);
    fprintf(' %5d  %s | %s\n', K, sprintf('%10.2f', res2a(j, :)), sprintf('%10.2f', res2b(j, :)));
end
writetable(array2table([K_list.', res2a, res2b], 'VariableNames', [{'snapshots'}, ...
    strcat('rmse_one_source_', names), strcat('resolved_two_sources_', names)]), ...
    fullfile(repo, 'experiments', 'method-comparison-snapshots.csv'));

%% 3. Correlated sources (20 deg apart, 20 dB)
rho_list = [0 0.3 0.5 0.7 0.8 0.9 0.95 0.99 1];
sepC = 20;
srcC = pair(sepC);
AC   = ura_steering(pos, prm.lambda, srcC(:, 1), srcC(:, 2));
res3 = zeros(numel(rho_list), 3, 2);
fprintf('\n--- 3. Correlated sources, 2x2, %d deg apart, 20 dB, fraction resolved (plain | with FB) ---\n', sepC);
for j = 1:numel(rho_list)
    for fb = 0:1
        res3(j, :, fb+1) = resolve_rate(AC, srcC, pos, scan, prm.K, 20, n_trials, fb, 2, rho_list(j));
    end
    fprintf(' rho %.2f  %s | %s\n', rho_list(j), sprintf('%8.2f', res3(j, :, 1)), sprintf('%8.2f', res3(j, :, 2)));
end
writetable(array2table([rho_list.', res3(:, :, 1), res3(:, :, 2)], 'VariableNames', [{'correlation'}, ...
    strcat('plain_', names), strcat('fb_', names)]), ...
    fullfile(repo, 'experiments', 'method-comparison-correlation.csv'));

%% 4. Wrong source count for MUSIC (two sources 20 deg apart, 20 dB). A 2x2 holds at most 3.
sepD = 20;
srcD = pair(sepD);
AD   = ura_steering(pos, prm.lambda, srcD(:, 1), srcD(:, 2));
L_list = 1:3;
res4 = zeros(numel(L_list), 1);
for i = 1:numel(L_list)
    hits = 0;
    for t = 1:n_trials
        X = simulate_array_data(AD, prm.K, 20);
        R = (X * X') / prm.K;
        P = doa_spectrum(R, scan.A, 'music', L_list(i));
        [ah, eh] = scan_peaks(scan, P, 2);
        hits = hits + two_sources_resolved(ah, eh, srcD(:, 1), srcD(:, 2));
    end
    res4(i) = hits / n_trials;
end
bm = resolve_rate(AD, srcD, pos, scan, prm.K, 20, n_trials, false, 2);
fprintf('\n--- 4. Two sources %d deg apart, MUSIC told L = 1/2/3: %s;  beamforming %.2f, MVDR %.2f (no L needed) ---\n', ...
        sepD, sprintf('%.2f ', res4), bm(1), bm(2));
writetable(table(L_list.', res4, 'VariableNames', {'music_L', 'fraction_resolved'}), ...
           fullfile(repo, 'experiments', 'method-comparison-wrong-L.csv'));

%% 5. Path errors, uncalibrated (two sources 20 deg apart, 20 dB)
ph_list = [0 2 5 10 15 20];
res5 = zeros(numel(ph_list), 3);
N    = size(pos, 2);
fprintf('\n--- 5. Uncalibrated phase spread, 2x2, %d deg apart, 20 dB, fraction resolved ---\n', sepB);
for i = 1:numel(ph_list)
    hits = zeros(1, 3);
    for t = 1:n_trials
        g = 10.^(0.5*randn(N, 1)/20) .* exp(1j*deg2rad(ph_list(i)*randn(N, 1)));
        X = g .* simulate_array_data(AB, prm.K, 20);
        R = (X * X') / prm.K;
        for m = 1:3
            P = doa_spectrum(R, scan.A, methods{m}, 2);
            [ah, eh] = scan_peaks(scan, P, 2);
            hits(m) = hits(m) + two_sources_resolved(ah, eh, srcB(:, 1), srcB(:, 2));
        end
    end
    res5(i, :) = hits / n_trials;
    fprintf(' %2d deg  %s\n', ph_list(i), sprintf('%8.2f', res5(i, :)));
end
writetable(array2table([ph_list.', res5], 'VariableNames', [{'phase_spread_deg'}, strcat('resolved_', names)]), ...
           fullfile(repo, 'experiments', 'method-comparison-path-errors.csv'));

%% 6. Example spectra: two sources 14 deg apart, 20 dB, cut along the diagonal
sepE = 14;
srcE = pair(sepE);
AE   = ura_steering(pos, prm.lambda, srcE(:, 1), srcE(:, 2));
X    = simulate_array_data(AE, prm.K, 20);
R    = (X * X') / prm.K;
tcut = -60:0.1:60;                                   % angle along the diagonal through c0
Acut = ura_steering(pos, prm.lambda, c0(1) + tcut/sqrt(2), c0(2) + tcut/sqrt(2));
Pcut = zeros(3, numel(tcut));
for m = 1:3
    p = doa_spectrum(R, Acut, methods{m}, 2);
    Pcut(m, :) = 10*log10(p / max(p));
end

%% 7. Run time per full-sky scan (1 deg grid, 32,761 directions)
X2 = simulate_array_data(AE, prm.K, 10);  R2 = (X2 * X2') / prm.K;
A4 = ura_steering(pos4, prm.lambda, srcE(:, 1), srcE(:, 2));
X4 = simulate_array_data(A4, prm.K, 10);  R4 = (X4 * X4') / prm.K;
tt = zeros(2, 3);
for m = 1:3
    tt(1, m) = timeit(@() doa_spectrum(R2, scan.A, methods{m}, 2));
    tt(2, m) = timeit(@() doa_spectrum(R4, scan4.A, methods{m}, 2));
end
fprintf('\n--- 7. Time per full-sky scan on this PC (ms): 2x2 %s | 4x4 (reference) %s ---\n', ...
        sprintf('%7.2f', 1e3*tt(1, :)), sprintf('%7.2f', 1e3*tt(2, :)));

%% Plots
f1 = newfig('Resolution', [100 100 1200 400]);
tl = tiledlayout(f1, 1, numel(snr_list), 'TileSpacing', 'compact');
for i = 1:numel(snr_list)
    ax = nexttile(tl); hold(ax, 'on');
    for m = 1:3, plot(ax, sep_list, res1(i, :, m), '-o', 'Color', cols(m, :), 'LineWidth', 1.4); end
    grid(ax, 'on'); ylim(ax, [-0.02 1.02]); xlabel(ax, 'separation (deg)'); ylabel(ax, 'fraction resolved');
    title(ax, sprintf('SNR %d dB', snr_list(i)));
end
legend(ax, names, 'Location', 'southeast');
title(tl, '2x2: how close can two sources be before each method merges them? (beam ~60\circ wide)');
save_fig(f1, repo, 'method_comparison_resolution');

f2 = newfig('Snapshots', [100 100 1100 420]);
tl = tiledlayout(f2, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl);
for m = 1:3, loglog(ax, K_list, res2a(:, m), '-o', 'Color', cols(m, :), 'LineWidth', 1.4); hold(ax, 'on'); end
grid(ax, 'on'); xlabel(ax, 'snapshots K'); ylabel(ax, 'RMSE (deg)'); title(ax, 'One source, 10 dB');
legend(ax, names, 'Location', 'northeast');
ax = nexttile(tl); hold(ax, 'on');
for m = 1:3, semilogx(ax, K_list, res2b(:, m), '-o', 'Color', cols(m, :), 'LineWidth', 1.4); end
set(ax, 'XScale', 'log'); grid(ax, 'on'); ylim(ax, [-0.02 1.02]);
xlabel(ax, 'snapshots K'); ylabel(ax, 'fraction resolved'); title(ax, sprintf('Two sources %d\\circ apart, 10 dB', sepB));
title(tl, '2x2: how many samples does each method need?');
save_fig(f2, repo, 'method_comparison_snapshots');

f3 = newfig('Correlation', [100 100 1100 420]);
tl = tiledlayout(f3, 1, 2, 'TileSpacing', 'compact');
for fb = 1:2
    ax = nexttile(tl); hold(ax, 'on');
    for m = 1:3, plot(ax, rho_list, res3(:, m, fb), '-o', 'Color', cols(m, :), 'LineWidth', 1.4); end
    grid(ax, 'on'); ylim(ax, [-0.02 1.02]); xlabel(ax, 'correlation between the sources (1 = exact echo)');
    ylabel(ax, 'fraction resolved');
    title(ax, ternary(fb == 1, 'Plain', 'With forward-backward averaging'));
end
legend(ax, names, 'Location', 'southwest');
title(tl, sprintf('2x2, two sources %d\\circ apart, 20 dB: echoes vs each method', sepC));
save_fig(f3, repo, 'method_comparison_correlation');

f4 = newfig('Wrong L and path errors', [100 100 1100 420]);
tl = tiledlayout(f4, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl);
cats = {'MUSIC L=1', 'MUSIC L=2', 'MUSIC L=3', 'MVDR', 'Beamforming'};
bar(ax, categorical(cats, cats), [res4; bm(2); bm(1)]);
grid(ax, 'on'); ylim(ax, [0 1.05]); ylabel(ax, 'fraction resolved');
title(ax, sprintf('Two sources %d\\circ apart: MUSIC told the wrong count', sepD));
ax = nexttile(tl); hold(ax, 'on');
for m = 1:3, plot(ax, ph_list, res5(:, m), '-o', 'Color', cols(m, :), 'LineWidth', 1.4); end
grid(ax, 'on'); ylim(ax, [-0.02 1.02]); xlabel(ax, 'uncalibrated phase spread (deg)'); ylabel(ax, 'fraction resolved');
title(ax, sprintf('Two sources %d\\circ apart vs path errors', sepB)); legend(ax, names, 'Location', 'west');
title(tl, '2x2, 20 dB');
save_fig(f4, repo, 'method_comparison_robustness');

f5 = newfig('Example spectra', [100 100 800 420]);
ax = axes(f5); hold(ax, 'on');
for m = 1:3, plot(ax, tcut, Pcut(m, :), 'Color', cols(m, :), 'LineWidth', 1.6); end
xline(ax, [-sepE/2 sepE/2], 'k:', 'LineWidth', 1.2);
grid(ax, 'on'); ylim(ax, [-40 2]); xlabel(ax, 'angle along the diagonal through the pair (deg)');
ylabel(ax, 'normalised spectrum (dB)'); legend(ax, [names, {'true sources'}], 'Location', 'southwest');
title(ax, sprintf('2x2, two sources %d\\circ apart, 20 dB: one data set, three methods', sepE));
save_fig(f5, repo, 'method_comparison_spectra');

f6 = newfig('Run time', [100 100 650 380]);
ax = axes(f6);
bar(ax, categorical({'2x2', '4x4 (reference)'}), 1e3*tt);
grid(ax, 'on'); ylabel(ax, 'ms per full-sky scan (1\circ grid)'); legend(ax, names, 'Location', 'northwest');
title(ax, 'Computation per estimate');
save_fig(f6, repo, 'method_comparison_runtime');
writetable(array2table(1e3*tt, 'RowNames', {'2x2', '4x4'}, 'VariableNames', strcat('ms_', names)), ...
           fullfile(repo, 'experiments', 'method-comparison-runtime.csv'), 'WriteRowNames', true);
fprintf('Saved CSVs in experiments/ and six plots in results/\n');

%% ------------------------------------------------------------------------
function frac = resolve_rate(A, src, pos, scan, K, snr_db, n_trials, use_fb, L, rho)
% Fraction of trials in which each method finds both sources.
% rho (optional): correlation between the two source signals.
if nargin < 10, rho = 0; end
hits = zeros(1, 3);
m3 = {'beamscan', 'mvdr', 'music'};
for t = 1:n_trials
    s1 = (randn(1, K) + 1j*randn(1, K)) / sqrt(2);
    s2 = (randn(1, K) + 1j*randn(1, K)) / sqrt(2);
    % correlation rho with s1; a real echo also arrives with some phase
    % shift of its own (path length), random from trial to trial
    s2 = exp(1j*2*pi*rand) * (rho * s1 + sqrt(1 - rho^2) * s2);
    X  = A * [s1; s2] + (randn(size(A, 1), K) + 1j*randn(size(A, 1), K)) / sqrt(2) * 10^(-snr_db/20);
    R  = (X * X') / K;
    if use_fb, R = fb_average(R); end
    for m = 1:3
        P = doa_spectrum(R, scan.A, m3{m}, L);
        [ah, eh] = scan_peaks(scan, P, 2);
        hits(m) = hits(m) + two_sources_resolved(ah, eh, src(:, 1), src(:, 2));
    end
end
frac = hits / n_trials;
end

function e = refine_error(R, method, pos, scan, prm, src)
P = doa_spectrum(R, scan.A, method, 1);
[azc, elc] = scan_peaks(scan, P, 1);
f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), method, 1);
[azf, elf] = refine_peak(f, azc, elc, scan.step);
e = angular_error(azf, elf, src(1), src(2));
end

function f = newfig(name, position)
f = figure('Name', name, 'Color', 'w', 'Position', position);
theme(f, 'light');
end

function save_fig(f, repo, name)
exportgraphics(f, fullfile(repo, 'results', [name '.png']), 'Resolution', 200);
end

function out = ternary(c, a, b)
if c, out = a; else, out = b; end
end
