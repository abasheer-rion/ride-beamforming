%% Power-only direction finding: one detector vs four receivers
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Our board has ONE power detector behind the phase shifters and combiner,
% not four receivers. For a switch setting w it reads the average power
%     p = w^H R w
% which is a linear equation in the unknown covariance R. Step through the
% 64 settings of the 2-bit shifters (element 1 fixed, since a common phase
% changes nothing), stack the equations, solve by least squares, and R comes
% back. Then beamforming, MVDR and MUSIC run as if we had four receivers.
% The derivation, and why 2-bit is the minimum, is in the worklog (A17).
%
% Every setting uses the REAL shifter states (phase and loss of each state)
% from phase_shifter_2bit.m (experiments/phase-shifter-states.csv). Run that
% first.
%
% Methods compared (2x2):
%   sweep        no maths: read all 64 settings, report where the loudest
%                setting's beam points (what a cheap switched-beam box does)
%   BF / MVDR / MUSIC, each two ways:
%     full       four receivers, R = X X^H / K           (the usual way)
%     power      R rebuilt from the 64 detector readings  (our hardware)
%
% Part A, one source, error vs SNR, with two kinds of beacon:
%   random   noise-like signal: its power wanders between readings
%   CW       a steady tone: constant power (what a signal generator sends)
% Part B, two sources on a diagonal, how often each method separates them.
% Part C, unequal antenna paths (10 deg / 0.5 dB spread), before and after
%   a calibration that itself uses only detector readings.
%
% Fairness note: each detector reading averages K snapshots, so power-only
% spends 64x as long listening as the four receivers do for one estimate.
% That's the price of one detector instead of four receivers.
%
% Output:  experiments/power-only-snr.csv
%          experiments/power-only-two-source.csv
%          experiments/power-only-path-errors.csv
%          results/power_only_snr.png
%          results/power_only_two_source.png
%          results/power_only_path_errors.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
rng(11);

%% Settings
prm       = ride_params();
src_az    = 30.27;  src_el = 20.13;     % off-grid source
snr_list  = [-10 -5 0 5 10 20 30];
n_trials  = 100;
sep_list  = [6 8 10 14 20 30 40];       % two-source separation (deg, along the diagonal)
two_snr   = 20;
two_trials = 100;
err_ph_sd = 10;  err_amp_sd = 0.5;      % path errors for Part C
err_snr   = 20;

pos  = ura_positions(2, 2, prm.d);
N    = size(pos, 2);
scan = make_scan_grid(pos, prm.lambda, 1.0);
K    = prm.K;

%% The 64 switch settings, built from the real shifter states
ps = readtable(fullfile(repo, 'experiments', 'phase-shifter-states.csv'));
st = 10.^(-(ps.insertion_loss_db - min(ps.insertion_loss_db))/20) .* exp(-1j*deg2rad(ps.phase_deg));
[i2, i3, i4] = ndgrid(1:4, 1:4, 1:4);
S = [ones(64, 1) i2(:) i3(:) i4(:)];
W = st(S).';                             % N x 64, one column per setting
% What the readings can and can't see. Phase-only control sends (almost)
% the same power through every path in every setting, so the readings only
% ever see the SUM of the diagonal entries R_nn, never each one. The full
% 16-unknown model is rank 13 with ideal states, and with our real states
% it only reaches 16 through their 0.8 dB loss differences, badly
% conditioned. So solve for 13 numbers instead: the total power (trace)
% and the real and imaginary parts of the 6 pairs R_mn (m < n), and set
% every R_nn = trace/N. That holds for plane waves with equal noise at each
% antenna; calibration takes care of unequal paths.
Wid  = exp(-1j*deg2rad([0 90 180 270].'));
Mid  = cell2mat(arrayfun(@(q) kron(Wid(S(q, :)).', Wid(S(q, :))'), (1:64).', 'UniformOutput', false));
pairs = nchoosek(1:N, 2);
M    = power_model(W, pairs);            % p = M * x, x = [trace; Re R_mn; Im R_mn]
S1   = S(all(S == 1 | S == 3, 2), :);    % the 1-bit subset (0/180 only)
fprintf('ideal 2-bit, full 16-unknown model: rank %d of 16\n', rank(Mid));
fprintf('1-bit, 13-unknown model: rank %d of 13 (imaginary parts never seen)\n', ...
        rank(power_model(st(S1).', pairs)));
fprintf('2-bit, 13-unknown model, real states: rank %d of 13, condition number %.1f\n', rank(M), cond(M));
% Where each setting's beam points (for the sweep baseline)
[~, ib]  = max(abs(W' * scan.A).^2, [], 2);
[ELg, AZg] = ndgrid(scan.el, scan.az);
beam_az = AZg(ib);  beam_el = ELg(ib);

methods = {'sweep', 'BF full', 'MVDR full', 'MUSIC full', 'BF power', 'MVDR power', 'MUSIC power'};
spec    = {'beamscan', 'mvdr', 'music'};
nm      = numel(methods);

%% Part A: one source, error vs SNR, random vs CW beacon
a     = ura_steering(pos, prm.lambda, src_az, src_el);
rowsA = {};
resA  = zeros(2, numel(snr_list), nm, 2);         % beacon x snr x method x [rmse fails]
for b = 1:2
    beacon = ternary(b == 1, 'random', 'cw');
    fprintf('\n--- Part A, one source (%.2f, %.2f), %s beacon, %d trials ---\n', src_az, src_el, beacon, n_trials);
    fprintf(['  SNR  ' repmat('%12s', 1, nm) '\n'], methods{:});
    for s = 1:numel(snr_list)
        err = zeros(n_trials, nm);
        for t = 1:n_trials
            g  = ones(N, 1);
            [Rf, Rp, p] = observe(a, g, W, M, K, snr_list(s), beacon);
            [~, iq] = max(p);
            err(t, 1) = angular_error(beam_az(iq), beam_el(iq), src_az, src_el);
            for m = 1:3
                err(t, 1+m) = one_source_error(Rf, spec{m}, pos, prm, scan, src_az, src_el);
                err(t, 4+m) = one_source_error(load_mvdr(Rp, spec{m}), spec{m}, pos, prm, scan, src_az, src_el);
            end
        end
        r = sqrt(mean(err.^2, 1));  f = 100*mean(err > 5, 1);
        resA(b, s, :, 1) = r;  resA(b, s, :, 2) = f;
        fprintf(['  %3d  ' repmat('%12.2f', 1, nm) '\n'], snr_list(s), r);
        for m = 1:nm
            rowsA(end+1, :) = {beacon, snr_list(s), methods{m}, r(m), f(m)}; %#ok<SAGROW>
        end
    end
end
writetable(cell2table(rowsA, 'VariableNames', {'beacon', 'snr_db', 'method', 'rmse_deg', 'fails_pct'}), ...
           fullfile(repo, 'experiments', 'power-only-snr.csv'));

%% Part B: two sources on a diagonal (they differ on both grid axes)
c0    = [10 5];                                   % midpoint (az, el)
rowsB = {};
resB  = zeros(numel(sep_list), 6);
fprintf('\n--- Part B, two equal CW sources on a diagonal, SNR %d dB, fraction resolved ---\n', two_snr);
fprintf(['  sep  ' repmat('%12s', 1, 6) '\n'], methods{2:end});
for s = 1:numel(sep_list)
    h   = sep_list(s) / (2*sqrt(2));
    src = [c0(1)-h c0(2)-h; c0(1)+h c0(2)+h];
    A2  = ura_steering(pos, prm.lambda, src(:, 1), src(:, 2));
    hits = zeros(1, 6);
    for t = 1:two_trials
        [Rf, Rp] = observe(A2, ones(N, 1), W, M, K, two_snr, 'cw');
        RR = {Rf, Rp};
        for k = 1:2
            for m = 1:3
                Ruse = RR{k}; if k == 2, Ruse = load_mvdr(Ruse, spec{m}); end
                P = doa_spectrum(Ruse, scan.A, spec{m}, 2);
                [ah, eh] = scan_peaks(scan, P, 2);
                col = (k-1)*3 + m;
                hits(col) = hits(col) + two_sources_resolved(ah, eh, src(:, 1), src(:, 2));
            end
        end
    end
    resB(s, :) = hits / two_trials;
    fprintf(['  %3d  ' repmat('%12.2f', 1, 6) '\n'], sep_list(s), resB(s, :));
    for m = 1:6
        rowsB(end+1, :) = {sep_list(s), methods{m+1}, resB(s, m)}; %#ok<SAGROW>
    end
end
writetable(cell2table(rowsB, 'VariableNames', {'separation_deg', 'method', 'fraction_resolved'}), ...
           fullfile(repo, 'experiments', 'power-only-two-source.csv'));

%% Part C: unequal antenna paths, before and after a power-only calibration
a0    = ura_steering(pos, prm.lambda, 0, 0);
resC  = zeros(2, nm);
fprintf('\n--- Part C, path errors %g deg / %.1f dB, SNR %d dB, CW, RMSE (deg) ---\n', err_ph_sd, err_amp_sd, err_snr);
for t = 1:n_trials
    g = 10.^(err_amp_sd*randn(N, 1)/20) .* exp(1j*deg2rad(err_ph_sd*randn(N, 1)));
    [Rf, Rp, p] = observe(a, g, W, M, K, err_snr, 'cw');
    % calibration: beacon straight ahead, using the SAME kind of data
    [Rfc, Rpc] = observe(a0, g, W, M, K, 30, 'cw');
    gf = path_gains(Rfc, a0);   gp = path_gains(Rpc, a0);
    Rf_cal = Rf ./ (gf * gf');  Rp_cal = Rp ./ (gp * gp');
    for c = 1:2
        [~, iq] = max(p);
        e = zeros(1, nm);
        e(1) = angular_error(beam_az(iq), beam_el(iq), src_az, src_el);   % sweep can't be calibrated this way
        RRf = ternary(c == 1, Rf, Rf_cal);  RRp = ternary(c == 1, Rp, Rp_cal);
        for m = 1:3
            e(1+m) = one_source_error(RRf, spec{m}, pos, prm, scan, src_az, src_el);
            e(4+m) = one_source_error(load_mvdr(RRp, spec{m}), spec{m}, pos, prm, scan, src_az, src_el);
        end
        resC(c, :) = resC(c, :) + e.^2;
    end
end
resC = sqrt(resC / n_trials);
fprintf(['        ' repmat('%12s', 1, nm) '\n'], methods{:});
fprintf(['  raw   ' repmat('%12.2f', 1, nm) '\n'], resC(1, :));
fprintf(['  cal   ' repmat('%12.2f', 1, nm) '\n'], resC(2, :));
writetable(table(methods.', resC(1, :).', resC(2, :).', 'VariableNames', ...
    {'method', 'rmse_uncalibrated_deg', 'rmse_calibrated_deg'}), ...
    fullfile(repo, 'experiments', 'power-only-path-errors.csv'));

%% Plots
cols = lines(4);
sty  = {'-', '--'};
fig1 = figure('Name', 'Power-only vs SNR', 'Color', 'w', 'Position', [100 100 1150 450]);
theme(fig1, 'light');
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
for b = 1:2
    ax = nexttile(tl);
    semilogy(ax, snr_list, squeeze(resA(b, :, 1, 1)), ':k', 'LineWidth', 1.4, 'Marker', 'x'); hold(ax, 'on');
    for k = 1:2
        for m = 1:3
            semilogy(ax, snr_list, squeeze(resA(b, :, 1 + (k-1)*3 + m, 1)), sty{k}, ...
                     'Color', cols(m+1, :), 'LineWidth', 1.4, 'Marker', 'o', 'MarkerSize', 4);
        end
    end
    grid(ax, 'on'); xlabel(ax, 'SNR per antenna (dB)'); ylabel(ax, 'angle error RMSE (deg)');
    title(ax, ternary(b == 1, 'Random (noise-like) beacon', 'CW beacon (steady tone)'));
    if b == 2
        legend(ax, [{'sweep (loudest setting)'}, strcat(methods(2:4), ''), strcat(methods(5:7), '')], ...
               'Location', 'northeast', 'NumColumns', 2);
    end
end
title(tl, '2x2 direction finding: four receivers (solid) vs one power detector (dashed)');
exportgraphics(fig1, fullfile(repo, 'results', 'power_only_snr.png'), 'Resolution', 200);

fig2 = figure('Name', 'Power-only two sources', 'Color', 'w', 'Position', [100 100 700 450]);
theme(fig2, 'light'); ax = axes(fig2); hold(ax, 'on');
for k = 1:2
    for m = 1:3
        plot(ax, sep_list, resB(:, (k-1)*3 + m), sty{k}, 'Color', cols(m+1, :), 'LineWidth', 1.4, 'Marker', 'o');
    end
end
grid(ax, 'on'); ylim(ax, [-0.02 1.02]);
xlabel(ax, 'separation between the two sources (deg)'); ylabel(ax, 'fraction of trials resolved');
title(ax, sprintf('2x2, two CW sources on a diagonal, SNR %d dB', two_snr));
legend(ax, methods(2:7), 'Location', 'southeast');
exportgraphics(fig2, fullfile(repo, 'results', 'power_only_two_source.png'), 'Resolution', 200);

fig3 = figure('Name', 'Power-only path errors', 'Color', 'w', 'Position', [100 100 800 420]);
theme(fig3, 'light'); ax = axes(fig3);
bar(ax, categorical(methods, methods), resC.');
set(ax, 'YScale', 'log'); ylim(ax, [0.02 40]); grid(ax, 'on'); ylabel(ax, 'angle error RMSE (deg)');
legend(ax, 'uncalibrated', 'calibrated (beacon straight ahead)', 'Location', 'northwest');
title(ax, sprintf('Unequal paths (%g\\circ / %.1f dB spread), SNR %d dB', err_ph_sd, err_amp_sd, err_snr));
exportgraphics(fig3, fullfile(repo, 'results', 'power_only_path_errors.png'), 'Resolution', 200);
fprintf('Saved three CSVs in experiments/ and three plots in results/\n');

%% ------------------------------------------------------------------------
function [Rf, Rp, p] = observe(Asrc, g, W, M, K, snr_db, beacon)
% One look at the scene, both ways.
%   Rf: four receivers, K snapshots.
%   Rp: one detector, each of the 64 settings averages its own K snapshots
%       (a new stretch of time, so a random beacon's power has moved on).
N  = size(Asrc, 1);
X  = g .* make_data(Asrc, K, snr_db, beacon);
Rf = (X * X') / K;
Q  = size(W, 2);
p  = zeros(Q, 1);
for q = 1:Q
    Xq   = g .* make_data(Asrc, K, snr_db, beacon);
    p(q) = mean(abs(W(:, q)' * Xq).^2);
end
x  = M \ p;                                        % least squares, 13 unknowns
pairs = nchoosek(1:N, 2);  np = size(pairs, 1);
Rp = eye(N) * x(1) / N;
for k = 1:np
    v = x(1+k) + 1j*x(1+np+k);
    Rp(pairs(k, 1), pairs(k, 2)) = v;
    Rp(pairs(k, 2), pairs(k, 1)) = conj(v);
end
[V, D] = eig(Rp);                                  % noise can push an eigenvalue
d  = max(real(diag(D)), 1e-9 * max(real(diag(D))));  % below 0; a real R can't have that
Rp = V * diag(d) * V';
end

function M = power_model(W, pairs)
% Rows: one per setting w. Columns: how much each unknown adds to p = w^H R w.
%   trace:     sum_n |w_n|^2 R_nn  ~  (sum_n |w_n|^2 / N) * trace
%   pair m<n:  w_m^* w_n R_mn + c.c. = 2 Re(c) Re(R_mn) - 2 Im(c) Im(R_mn),  c = w_m^* w_n
Q  = size(W, 2);  N = size(W, 1);  np = size(pairs, 1);
M  = zeros(Q, 1 + 2*np);
for q = 1:Q
    w = W(:, q);
    M(q, 1) = sum(abs(w).^2) / N;
    c = conj(w(pairs(:, 1))) .* w(pairs(:, 2));
    M(q, 2:1+np)  = 2*real(c).';
    M(q, 2+np:end) = -2*imag(c).';
end
end

function X = make_data(Asrc, K, snr_db, beacon)
% Sources plus noise. 'random': complex Gaussian signals. 'cw': unit-power
% tones with random start phases, spaced a whole number of cycles (5) apart
% over the K-sample window, so two CW sources don't leak into each other's
% readings. A real detector averages for milliseconds, far longer than one
% cycle of a kHz-scale offset, so this is the realistic case.
[N, L] = size(Asrc);
switch beacon
    case 'random'
        S = (randn(L, K) + 1j*randn(L, K)) / sqrt(2);
    case 'cw'
        k = 0:K-1;
        S = exp(1j*(2*pi*((1:L).' * 5/K) * k + 2*pi*rand(L, 1)));
end
noise = (randn(N, K) + 1j*randn(N, K)) / sqrt(2) * 10^(-snr_db/20);
X = Asrc * S + noise;
end

function e = one_source_error(R, method, pos, prm, scan, az, el)
% Coarse scan, zoom in, true angle error.
P = doa_spectrum(R, scan.A, method, 1);
[azc, elc] = scan_peaks(scan, P, 1);
f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), method, 1);
[azf, elf] = refine_peak(f, azc, elc, scan.step);
e = angular_error(azf, elf, az, el);
end

function g = path_gains(Rcal, a0)
% With the beacon straight ahead, the strongest eigenvector of R is the
% path gains times the (known) steering vector. Divide it out.
[V, D] = eig(Rcal);
[~, k] = max(real(diag(D)));
g = V(:, k) ./ a0;
g = g / g(1);              % only gains relative to element 1 matter
end

function out = ternary(c, a, b)
if c, out = a; else, out = b; end
end

function R = load_mvdr(R, method)
% MVDR divides by the smallest eigenvalues of R. In a rebuilt R those carry
% the reconstruction error, so a tiny error there swings MVDR's answer.
% Standard fix (robust MVDR): add 1% of the average power to the diagonal.
% Used only for MVDR on the rebuilt R; beamforming and MUSIC don't need it.
if strcmp(method, 'mvdr')
    R = R + 0.01 * real(trace(R)) / size(R, 1) * eye(size(R, 1));
end
end
