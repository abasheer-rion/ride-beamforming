%% Channel errors: what unequal antenna paths do, and whether calibration fixes it
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Every other script assumes the four antenna paths are identical. Real ones
% are not: cables, connectors, switches and solder joints each add a little
% gain and phase of their own. Each path n gets an unknown complex gain
%     g_n = 10^(da_n/20) * exp(j*dp_n)
% with da_n (dB) and dp_n (deg) random, different for every board.
%
% Part 1, receive (direction finding, 2x2 MUSIC):
%   sweep the phase error spread, with 0.5 dB amplitude spread, and score
%   the angle error. Then repeat with a one-shot calibration: put the beacon
%   straight in front (broadside, where every path should read the same),
%   measure each path, divide it out.
% Part 2, transmit (2x2 beam steering with the 2-bit phase shifter):
%   each antenna can only be set to 0/90/180/270 deg. Those states are not
%   perfect either: their phase and loss errors come from
%   phase_shifter_2bit.m (experiments/phase-shifter-states.csv; run that
%   first). On top go random path errors. Score how much signal reaches a
%   target at each azimuth, compared with a perfect, continuous phase
%   shifter aimed straight at it.
%
% Output:  experiments/ura-channel-errors-doa.csv
%          experiments/ura-channel-errors-steering.csv
%          results/ura_channel_errors.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
rng(7);

%% Settings
prm        = ride_params();
src_az     = 30.27;  src_el = 20.13;        % off-grid source, as in the spacing sweep
snr_db     = 20;
n_trials   = 200;                           % boards per error level
amp_sd_db  = 0.5;                           % amplitude spread between paths
ph_sd_list = [0 2 5 10 15 20 30];           % phase spread between paths (deg)
cal_snr_db = 30;                            % beacon close and straight ahead
steer_az   = -60:1:60;                      % transmit targets (el 0)
tx_ph_sd   = [0 5 10];                      % random phase spread on top of the shifter
tx_trials  = 200;

pos  = ura_positions(2, 2, prm.d);
N    = size(pos, 2);
scan = make_scan_grid(pos, prm.lambda, 1.0);
a    = ura_steering(pos, prm.lambda, src_az, src_el);
a0   = ura_steering(pos, prm.lambda, 0, 0);

%% Part 1: direction finding with path errors, before and after calibration
rows1 = {};
fprintf('--- 2x2 MUSIC, source (%.2f, %.2f), SNR %d dB, amplitude spread %.1f dB ---\n', ...
        src_az, src_el, snr_db, amp_sd_db);
fprintf('phase spread   uncalibrated: RMSE / fails     calibrated: RMSE / fails\n');
for ph_sd = ph_sd_list
    e_raw = zeros(n_trials, 1);  e_cal = e_raw;
    for t = 1:n_trials
        g = 10.^(amp_sd_db*randn(N, 1)/20) .* exp(1j*deg2rad(ph_sd*randn(N, 1)));
        X = g .* simulate_array_data(a, prm.K, snr_db, 1);       % errors sit in each path
        R = (X * X') / prm.K;
        e_raw(t) = music_error(R, pos, prm, scan, src_az, src_el);

        % calibration: beacon at broadside, take the dominant eigenvector
        Xc = g .* simulate_array_data(a0, prm.K, cal_snr_db, 1);
        [V, D] = eig((Xc * Xc') / prm.K);
        [~, k] = max(real(diag(D)));
        gh = V(:, k) ./ a0;  gh = gh / gh(1);                  % estimated path gains
        Rc = (X ./ gh) * (X ./ gh)' / prm.K;
        e_cal(t) = music_error(Rc, pos, prm, scan, src_az, src_el);
    end
    r = [rms(e_raw), 100*mean(e_raw > 5), rms(e_cal), 100*mean(e_cal > 5)];
    fprintf('   %4.0f deg      %6.2f deg / %5.1f %%        %6.2f deg / %5.1f %%\n', ph_sd, r);
    rows1(end+1, :) = [{ph_sd, amp_sd_db}, num2cell(r)]; %#ok<SAGROW>
end
T1 = cell2table(rows1, 'VariableNames', {'phase_spread_deg', 'amp_spread_db', 'rmse_uncal_deg', ...
    'fails_uncal_pct', 'rmse_cal_deg', 'fails_cal_pct'});
writetable(T1, fullfile(repo, 'experiments', 'ura-channel-errors-doa.csv'));

%% Part 2: transmit steering with the real 2-bit states
ps = readtable(fullfile(repo, 'experiments', 'phase-shifter-states.csv'));
st_phase = deg2rad(ps.phase_deg);                       % actual delay of each state
st_amp   = 10.^(-(ps.insertion_loss_db - min(ps.insertion_loss_db))/20);  % relative
A_t = ura_steering(pos, prm.lambda, steer_az, zeros(size(steer_az)));
rows2 = {};
res   = zeros(numel(tx_ph_sd), numel(steer_az), 2);   % mean and 5th-percentile loss
fprintf('\n--- 2x2 transmit, 2-bit states from phase_shifter_2bit, amplitude spread %.1f dB ---\n', amp_sd_db);
fprintf('random phase spread   signal lost vs perfect steering over +/-60 deg: mean / worst angle / worst 5%% of boards\n');
for i = 1:numel(tx_ph_sd)
    for j = 1:numel(steer_az)
        % Toward the target, antenna n's signal arrives with phase angle(a_n)
        % minus the delay we set. A perfect shifter cancels angle(a_n)
        % exactly; ours picks the nearest of its four (imperfect) delays.
        % Phases relative to element 1: only differences matter, and from the
        % array centre the needed phases sit at +/-45 deg, exactly between
        % two states, so rounding would split them the wrong way.
        pa   = angle(A_t(:, j) ./ A_t(1, j));
        idx  = mod(round(pa / (pi/2)), 4) + 1;
        w    = st_amp(idx) .* exp(1j*(pa - st_phase(idx)));   % what is left after the shifter
        loss = zeros(tx_trials, 1);
        for t = 1:tx_trials
            g = 10.^(amp_sd_db*randn(N, 1)/20) .* exp(1j*deg2rad(tx_ph_sd(i)*randn(N, 1)));
            loss(t) = -20*log10(abs(sum(g .* w)) / N);         % 0 dB = perfect steering
        end
        res(i, j, :) = [mean(loss), prctile(loss, 95)];
    end
    m = squeeze(res(i, :, 1));  p = squeeze(res(i, :, 2));
    fprintf('       %4.0f deg            %5.2f dB / %5.2f dB / %5.2f dB\n', tx_ph_sd(i), mean(m), max(m), max(p));
    rows2(end+1, :) = {tx_ph_sd(i), amp_sd_db, mean(m), max(m), max(p)}; %#ok<SAGROW>
end
T2 = cell2table(rows2, 'VariableNames', {'phase_spread_deg', 'amp_spread_db', 'mean_loss_db', ...
    'worst_angle_loss_db', 'worst_angle_95pct_board_loss_db'});
writetable(T2, fullfile(repo, 'experiments', 'ura-channel-errors-steering.csv'));
fprintf('(the shifter''s own ~3 dB through-loss is not counted here, only the steering loss)\n');

%% Plot
fig = figure('Name', 'Channel errors', 'Color', 'w', 'Position', [100 100 1150 430]);
theme(fig, 'light');
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl);
semilogy(ax, T1.phase_spread_deg, T1.rmse_uncal_deg, '-o', T1.phase_spread_deg, T1.rmse_cal_deg, '-s', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'phase spread between antenna paths (deg, 1 sigma)');
ylabel(ax, 'angle error RMSE (deg)');
title(ax, sprintf('Direction finding, 2x2 MUSIC, SNR %d dB', snr_db));
legend(ax, 'uncalibrated', 'after one broadside calibration', 'Location', 'northwest');

ax = nexttile(tl); hold(ax, 'on');
for i = 1:numel(tx_ph_sd)
    plot(ax, steer_az, squeeze(res(i, :, 1)), 'LineWidth', 1.4);
end
plot(ax, steer_az, squeeze(res(end, :, 2)), 'k:', 'LineWidth', 1.2);
yline(ax, 3, 'r--', 'TA limit 3 dB', 'LabelHorizontalAlignment', 'left');
grid(ax, 'on'); xlabel(ax, 'target azimuth (deg)'); ylabel(ax, 'signal lost vs perfect steering (dB)');
title(ax, 'Transmit steering with the 2-bit shifter');
legend(ax, [compose('mean, %g\\circ random spread', tx_ph_sd), {sprintf('worst 5%% of boards, %g\\circ', tx_ph_sd(end))}], ...
       'Location', 'north');
title(tl, sprintf('Unequal antenna paths (%.1f dB amplitude spread in both)', amp_sd_db));
exportgraphics(fig, fullfile(repo, 'results', 'ura_channel_errors.png'), 'Resolution', 200);
fprintf('Saved two CSVs in experiments/ and one plot in results/\n');

%% ------------------------------------------------------------------------
function e = music_error(R, pos, prm, scan, az, el)
% MUSIC on the coarse grid, zoom in, return the true angle error (deg).
P = doa_spectrum(R, scan.A, 'music', 1);
[azc, elc] = scan_peaks(scan, P, 1);
f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), 'music', 1);
[azf, elf] = refine_peak(f, azc, elc, scan.step);
e = angular_error(azf, elf, az, el);
end
