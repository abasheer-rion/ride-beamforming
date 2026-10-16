%% Find, then steer: the full loop on the 2x2 with one power detector
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% MUSIC finds the beacon; it does not steer. Steering is plain beamforming
% toward the angle MUSIC found, with the 2-bit switches. The loop, exactly
% as the STM32 would run it:
%
%   1. LISTEN   step through the 64 switch settings, read the detector at each
%   2. REBUILD  solve for R (13 unknowns), divide out the stored calibration
%   3. FIND     MUSIC on R  ->  (az_hat, el_hat)
%   4. STEER    of the 64 settings, pick the one that sends the most power
%               toward (az_hat, el_hat), using the calibrated path gains:
%                   q* = argmax_q | sum_n  g_hat_n * s_qn * a_n(az_hat, el_hat) |
%   5. HOLD     transmit with q*; repeat 1-4 to track
%
% Physical model: phase shifter n multiplies its antenna's signal by the
% state value s = (relative loss) * exp(-j*delay), from phase_shifter_2bit.m.
% Receive: the combiner outputs y = sum_n s_n g_n x_n. Transmit (antennas
% are reciprocal): the field toward u is F = sum_n g_n s_n a_n(u). g_n are
% the unknown path gains (cables, connectors, solder), random per board.
%
% Scored by the signal the chosen beam puts on the TRUE target, relative to
% a perfect, continuous phase shifter on a perfect board (0 dB):
%   - find + steer, calibrated     (the real system)
%   - best 2-bit setting, oracle   (knows the true angle and gains: the floor)
%   - find + steer, uncalibrated   (skip the calibration step)
%
% Output:  experiments/find-then-steer.csv
%          results/find_then_steer_example.png
%          results/find_then_steer_loss.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
rng(31);

%% Settings
prm      = ride_params();
az_list  = -60:5:60;
el_list  = [0 20];
n_boards = 50;                 % boards (random path errors) per target
snr_db   = 20;                 % CW beacon
ph_sd    = 10;  amp_sd = 0.5;  % path errors (deg, dB)
ex_target = [25 10];           % the example in the first plot

pos  = ura_positions(2, 2, prm.d);
N    = size(pos, 2);
K    = prm.K;
scan = make_scan_grid(pos, prm.lambda, 1.0);
a0   = ura_steering(pos, prm.lambda, 0, 0);

ps = readtable(fullfile(repo, 'experiments', 'phase-shifter-states.csv'));
st = 10.^(-(ps.insertion_loss_db - min(ps.insertion_loss_db))/20) .* exp(-1j*deg2rad(ps.phase_deg));
[i2, i3, i4] = ndgrid(1:4, 1:4, 1:4);
S  = st([ones(64, 1) i2(:) i3(:) i4(:)]).';      % N x 64: the state values per setting
Wrx   = conj(S);                                   % y = sum s x = Wrx^H x
pairs = nchoosek(1:N, 2);
M     = power_model(Wrx, pairs);

%% Main sweep
rows = {};
res  = zeros(numel(el_list), numel(az_list), 4);   % mean loss: cal / oracle / uncal, doa err
fprintf('--- Find then steer, 2x2, %d dB CW, path errors %g deg / %.1f dB, %d boards per target ---\n', ...
        snr_db, ph_sd, amp_sd, n_boards);
fprintf(' el   az   loss: find+steer(cal)  oracle 2-bit  find+steer(uncal) | MUSIC error (cal)\n');
for ie = 1:numel(el_list)
    for ia = 1:numel(az_list)
        tgt = [az_list(ia) el_list(ie)];
        a_t = ura_steering(pos, prm.lambda, tgt(1), tgt(2));
        L = zeros(n_boards, 3);  e = zeros(n_boards, 1);
        for b = 1:n_boards
            g = 10.^(amp_sd*randn(N, 1)/20) .* exp(1j*deg2rad(ph_sd*randn(N, 1)));
            [R, g_hat] = listen_and_calibrate(a_t, a0, g, Wrx, M, pairs, K, snr_db);
            % calibrated
            [azc, elc] = music_find(R ./ (g_hat * g_hat'), pos, prm, scan);
            q = best_setting(S, g_hat, ura_steering(pos, prm.lambda, azc, elc));
            L(b, 1) = loss_db(S(:, q), g, a_t, N);
            e(b)    = angular_error(azc, elc, tgt(1), tgt(2));
            % oracle: the best any 2-bit setting can do on this board
            L(b, 2) = min(arrayfun(@(qq) loss_db(S(:, qq), g, a_t, N), 1:64));
            % uncalibrated
            [azu, elu] = music_find(R, pos, prm, scan);
            q = best_setting(S, ones(N, 1), ura_steering(pos, prm.lambda, azu, elu));
            L(b, 3) = loss_db(S(:, q), g, a_t, N);
        end
        res(ie, ia, :) = [mean(L, 1), sqrt(mean(e.^2))];
        rows(end+1, :) = {tgt(1), tgt(2), mean(L(:, 1)), max(L(:, 1)), mean(L(:, 2)), ...
                          mean(L(:, 3)), max(L(:, 3)), sqrt(mean(e.^2))}; %#ok<SAGROW>
        if mod(az_list(ia), 15) == 0
            fprintf(' %3d  %4d     %5.2f dB             %5.2f dB        %5.2f dB         | %5.2f deg\n', ...
                    tgt(2), tgt(1), res(ie, ia, 1), res(ie, ia, 2), res(ie, ia, 3), res(ie, ia, 4));
        end
    end
end
T = cell2table(rows, 'VariableNames', {'az_deg', 'el_deg', 'loss_cal_mean_db', 'loss_cal_worst_db', ...
    'loss_oracle_mean_db', 'loss_uncal_mean_db', 'loss_uncal_worst_db', 'music_rmse_cal_deg'});
writetable(T, fullfile(repo, 'experiments', 'find-then-steer.csv'));
fprintf('\nOver all targets: find+steer (cal) mean %.2f dB, worst board %.2f dB | oracle mean %.2f dB | uncal mean %.2f dB, worst %.2f dB\n', ...
        mean(T.loss_cal_mean_db), max(T.loss_cal_worst_db), mean(T.loss_oracle_mean_db), ...
        mean(T.loss_uncal_mean_db), max(T.loss_uncal_worst_db));
fprintf('Calibrated MUSIC error over all targets: %.2f deg RMS\n', sqrt(mean(T.music_rmse_cal_deg.^2)));

%% Example: one beacon, one board, the whole loop
g = 10.^(amp_sd*randn(N, 1)/20) .* exp(1j*deg2rad(ph_sd*randn(N, 1)));
a_t = ura_steering(pos, prm.lambda, ex_target(1), ex_target(2));
[R, g_hat] = listen_and_calibrate(a_t, a0, g, Wrx, M, pairs, K, snr_db);
Rc = R ./ (g_hat * g_hat');
[azc, elc] = music_find(Rc, pos, prm, scan);
q  = best_setting(S, g_hat, ura_steering(pos, prm.lambda, azc, elc));
az = -90:0.25:90;
Acut = ura_steering(pos, prm.lambda, az, ex_target(2) * ones(size(az)));
Pm = doa_spectrum(Rc, Acut, 'music', 1);   Pm = 10*log10(Pm / max(Pm));
Bq = 20*log10(abs(sum(g .* S(:, q) .* Acut, 1)) / N);       % chosen 2-bit beam
Bi = 20*log10(abs(sum(conj(a_t) .* Acut, 1)) / N);          % perfect beam
fprintf('\nExample: beacon (%g, %g) -> MUSIC (%.2f, %.2f) -> setting %d, states %s deg -> %.2f dB on target\n', ...
        ex_target, azc, elc, q, mat2str(round(-rad2deg(angle(S(:, q))).' / 90) * 90), ...
        loss_db(S(:, q), g, a_t, N) * -1);

fig1 = figure('Name', 'Find then steer: example', 'Color', 'w', 'Position', [100 100 1150 430]);
theme(fig1, 'light');
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl);
plot(ax, az, Pm, 'LineWidth', 1.6, 'Color', [0.30 0.75 0.93]); hold(ax, 'on');
xline(ax, ex_target(1), 'k:', 'beacon', 'LineWidth', 1.2);
grid(ax, 'on'); ylim(ax, [-40 2]); xlim(ax, [-90 90]);
xlabel(ax, sprintf('azimuth (deg), elevation %d', ex_target(2))); ylabel(ax, 'MUSIC spectrum (dB)');
title(ax, sprintf('1-3. Listen, rebuild R, MUSIC: found %.1f\\circ', azc));
ax = nexttile(tl);
plot(ax, az, Bi, '--', 'LineWidth', 1.4, 'Color', [0.55 0.55 0.55]); hold(ax, 'on');
plot(ax, az, Bq, 'LineWidth', 1.8, 'Color', [0.96 0.64 0.38]);
xline(ax, ex_target(1), 'k:', 'beacon', 'LineWidth', 1.2);
grid(ax, 'on'); ylim(ax, [-30 2]); xlim(ax, [-90 90]);
xlabel(ax, sprintf('azimuth (deg), elevation %d', ex_target(2))); ylabel(ax, 'transmit beam (dB)');
legend(ax, 'perfect phase shifter', 'chosen 2-bit setting', 'Location', 'south');
title(ax, '4. Steer: best of the 64 settings');
title(tl, 'The whole loop with one power detector (2x2, real board errors, calibrated)');
exportgraphics(fig1, fullfile(repo, 'results', 'find_then_steer_example.png'), 'Resolution', 200);

fig2 = figure('Name', 'Find then steer: loss', 'Color', 'w', 'Position', [100 100 1100 430]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, numel(el_list), 'TileSpacing', 'compact');
for ie = 1:numel(el_list)
    ax = nexttile(tl); hold(ax, 'on');
    plot(ax, az_list, squeeze(res(ie, :, 2)), '--', 'LineWidth', 1.4, 'Color', [0.55 0.55 0.55]);
    plot(ax, az_list, squeeze(res(ie, :, 1)), '-o', 'LineWidth', 1.6, 'Color', [0.30 0.75 0.93], 'MarkerSize', 4);
    plot(ax, az_list, squeeze(res(ie, :, 3)), '-s', 'LineWidth', 1.4, 'Color', [0.91 0.44 0.32], 'MarkerSize', 4);
    yline(ax, 3, 'r--', 'TA limit 3 dB', 'LabelHorizontalAlignment', 'left');
    grid(ax, 'on'); xlabel(ax, 'beacon azimuth (deg)'); ylabel(ax, 'signal lost on target (dB)');
    title(ax, sprintf('elevation %d\\circ', el_list(ie)));
end
legend(ax, 'best 2-bit setting (oracle)', 'find + steer, calibrated', 'find + steer, uncalibrated', 'Location', 'north');
title(tl, sprintf('Signal on the true target vs a perfect array, mean of %d boards', n_boards));
exportgraphics(fig2, fullfile(repo, 'results', 'find_then_steer_loss.png'), 'Resolution', 200);
fprintf('Saved one CSV in experiments/ and two plots in results/\n');

%% ------------------------------------------------------------------------
function [R, g_hat] = listen_and_calibrate(a_t, a0, g, Wrx, M, pairs, K, snr_db)
% Steps 1-2: 64 detector readings with the beacon at the target, and (once,
% stored) 64 with the beacon straight ahead for calibration.
R    = rebuild(a_t, g, Wrx, M, pairs, K, snr_db);
Rcal = rebuild(a0,  g, Wrx, M, pairs, K, 30);
[V, D] = eig(Rcal);
[~, k] = max(real(diag(D)));
g_hat  = V(:, k) ./ a0;
g_hat  = g_hat / g_hat(1);           % gains relative to element 1
end

function R = rebuild(a, g, Wrx, M, pairs, K, snr_db)
N = size(a, 1);  Q = size(Wrx, 2);  p = zeros(Q, 1);
for q = 1:Q
    k = 0:K-1;
    X = g .* (a * exp(1j*(2*pi*5/K*k + 2*pi*rand))) + ...
        (randn(N, K) + 1j*randn(N, K)) / sqrt(2) * 10^(-snr_db/20);
    p(q) = mean(abs(Wrx(:, q)' * X).^2);
end
x  = M \ p;
np = size(pairs, 1);
R  = eye(N) * x(1) / N;
for k = 1:np
    v = x(1+k) + 1j*x(1+np+k);
    R(pairs(k, 1), pairs(k, 2)) = v;
    R(pairs(k, 2), pairs(k, 1)) = conj(v);
end
end

function M = power_model(W, pairs)
% p = w^H R w with phase-only control: unknowns [trace; Re R_mn; Im R_mn]
Q = size(W, 2);  N = size(W, 1);  np = size(pairs, 1);
M = zeros(Q, 1 + 2*np);
for q = 1:Q
    w = W(:, q);
    M(q, 1) = sum(abs(w).^2) / N;
    c = conj(w(pairs(:, 1))) .* w(pairs(:, 2));
    M(q, 2:1+np)   = 2*real(c).';
    M(q, 2+np:end) = -2*imag(c).';
end
end

function [az, el] = music_find(R, pos, prm, scan)
P = doa_spectrum(R, scan.A, 'music', 1);
[az, el] = scan_peaks(scan, P, 1);
f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), 'music', 1);
[az, el] = refine_peak(f, az, el, scan.step);
end

function q = best_setting(S, g_hat, a)
% Step 4: the setting whose transmit beam puts the most power toward a,
% through the (estimated) path gains.
[~, q] = max(abs(sum(g_hat .* S .* a, 1)));
end

function L = loss_db(s, g, a_t, N)
% Signal on the true target vs a perfect continuous shifter on a perfect board.
L = -20*log10(abs(sum(g .* s .* a_t)) / N);
end
