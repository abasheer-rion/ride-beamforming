%% 5.8 GHz bandpass filter in front of the power detector
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% The receive chain is
%
%   4 antennas -> phase shifters -> combiner -> LNA -> BANDPASS -> AD8318 -> STM32
%
% The AD8318 measures ALL the power from 1 MHz to 8 GHz. Without a filter it
% hears 2.4 GHz Wi-Fi, and once there is an LNA in front of it, it hears the
% LNA's own noise across its whole 0.5-8 GHz band. A bandpass filter around
% 5.8 GHz keeps only our band. It has to be bandpass: a low-pass passes
% everything below 5.8 GHz, Wi-Fi included.
%
% This script answers four questions:
%   1. How wide should the passband be, and how many resonators? A narrow
%      filter rejects more but loses more on lossy FR4.
%   2. FR4's dielectric constant varies between batches (4.2-4.7). That
%      moves the passband. Does 5.8 GHz stay inside it?
%   3. What does each filter do to the noise floor and the receive range?
%   4. Does a real printed coupled-line filter (EM simulation) behave like
%      the circuit model, and what are its dimensions?
%
% Models:
%   Parts 1-3: a Chebyshev ladder (series and shunt LC resonators), with
%     each resonator's loss set by the unloaded Q of a 50 ohm FR4 microstrip
%     line from RF Toolbox. Fast, and good for comparing designs. Ignores
%     radiation, the spurious passband at 2*f0, and layout effects.
%   Part 4: the printed coupled-line filter from RF PCB Toolbox
%     (filterCoupledLine), solved with its EM solver. Slow (about 30 s per
%     frequency). Set run_em = false to skip it.
%
% Output:  experiments/bandpass-filter-designs.csv
%          experiments/bandpass-filter-tolerance.csv
%          experiments/bandpass-filter-em.csv          (if run_em)
%          results/bandpass_filter_response.png
%          results/bandpass_filter_tolerance_range.png
%          results/bandpass_filter_em.png              (if run_em)

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Settings (same board as phase_shifter_2bit.m)
er        = 4.4;       % FR4 dielectric constant (datasheets: 4.2-4.7)
tand      = 0.02;      % FR4 loss tangent
h         = 1.6e-3;    % board thickness (m)
t_cu      = 35e-6;     % 1 oz copper
sigma_cu  = 5.8e7;     % copper conductivity (S/m)
f0        = prm.f;     % 5.8 GHz
band      = [5.725e9 5.875e9];   % 5.8 GHz ISM band
ripple_db = 0.1;       % Chebyshev passband ripple
orders    = [3 5];
fbw_list  = [0.05 0.10 0.15 0.20];   % fractional bandwidth
er_list   = 4.2:0.05:4.7;
f_probe   = [2.44e9 5.18e9 5.50e9];  % 2.4 GHz Wi-Fi, 5 GHz Wi-Fi ch 36, 5.5 GHz
f         = linspace(1e9, 12e9, 4401);

% Link budget for the range column (see the hardware worklog, H11)
p_tx      = 0;         % beacon (dBm)
g_ant     = 2;         % each antenna (dBi), not measured
g_array   = 6;         % 2x2 array gain (dB)
board_db  = 4;         % shifters + combiner loss (dB)
g_lna     = 2 * 19.2;  % two PMA3-83LN+ in a row (dB)
nf_lna    = 2.2;       % first LNA noise figure (dB)
lna_bw    = 7.5e9;     % LNA band, 0.5-8 GHz: the noise bandwidth with no filter
det_floor = -60;       % AD8318 usable floor (dBm)

% EM run of one printed filter (Part 4)
run_em    = true;
em_order  = 3;
em_fbw    = 0.10;
em_scale  = 0.922;     % coupled-line length scale. The toolbox's design()
                       % put the untuned filter's centre at about 5.35 GHz
                       % in EM; 5.35/5.8 = 0.922 moves it back to 5.8 GHz.
em_f      = (4.8:0.15:6.6) * 1e9;

%% Unloaded Q of an FR4 microstrip resonator
% Q_u = beta / (2 alpha), from the loss and phase of a 50 ohm line.
w50  = width_for_z0(50, er, h, t_cu, f0);
mk   = @(epsr, L) txlineMicrostrip('Width', w50, 'Height', h, 'Thickness', t_cu, ...
          'EpsilonR', epsr, 'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
s21  = rfparam(sparameters(mk(er, 0.1), f0), 2, 1);
alph = -log(abs(s21)) / 0.1;              % Np/m
beta = phase_const(mk, er, f0);           % rad/m
Qu   = beta / (2 * alph);
eeff0 = (beta * prm.lambda / (2*pi))^2;
fprintf('--- Board: FR4 er=%.1f, tan d=%.3f, h=%.1f mm ---\n', er, tand, h*1e3);
fprintf('50 ohm width %.2f mm, effective er %.2f, line loss %.2f dB/cm\n', ...
        w50*1e3, eeff0, 8.686*alph/100);
fprintf('unloaded Q of a resonator: %.0f\n', Qu);

%% 1. Compare designs
rows = {};
resp = struct('N', {}, 'fbw', {}, 's21', {});
fprintf('\n--- Designs (0.1 dB Chebyshev, Q_u = %.0f) ---\n', Qu);
fprintf(' N   FBW    IL@5.8  worst in band  2.44 GHz  5.18 GHz  5.5 GHz   noise BW\n');
for N = orders
    for fbw = fbw_list
        S21 = ladder_s21(f, f0, fbw, N, ripple_db, Qu);
        il  = -20*log10(abs(interp1(f, S21, f0)));
        inb = f >= band(1) & f <= band(2);
        wil = max(-20*log10(abs(S21(inb))));
        rej = -20*log10(abs(interp1(f, S21, f_probe))) - il;     % relative to passband
        bn  = trapz(f, abs(S21).^2) / max(abs(S21))^2;
        fprintf('%2d   %3.0f%%   %5.2f dB   %5.2f dB      %5.1f dB  %5.1f dB  %5.1f dB  %4.0f MHz\n', ...
                N, fbw*100, il, wil, rej(1), rej(2), rej(3), bn/1e6);
        rows(end+1, :) = {N, fbw*100, il, wil, rej(1), rej(2), rej(3), bn/1e6}; %#ok<SAGROW>
        resp(end+1) = struct('N', N, 'fbw', fbw, 's21', S21); %#ok<SAGROW>
    end
end
D = cell2table(rows, 'VariableNames', {'order', 'fbw_pct', 'il_5800_db', 'worst_il_in_band_db', ...
    'rej_2440_db', 'rej_5180_db', 'rej_5500_db', 'noise_bw_mhz'});

%% 2. FR4 tolerance: the passband moves with er
% The resonators are fixed lengths, so the whole response scales with
% 1/sqrt(eeff). A board with a higher er puts the passband lower.
rowsT = {};
for e = er_list
    shift = phase_const(mk, e, f0) / beta;        % f_centre(actual) = f0 / shift
    for k = 1:numel(resp)
        il = -20*log10(abs(interp1(f, resp(k).s21, f0 * shift)));
        rowsT(end+1, :) = {e, resp(k).N, resp(k).fbw*100, f0/shift/1e9, il}; %#ok<SAGROW>
    end
end
T = cell2table(rowsT, 'VariableNames', {'epsilon_r', 'order', 'fbw_pct', 'centre_ghz', 'il_5800_db'});
writetable(T, fullfile(repo, 'experiments', 'bandpass-filter-tolerance.csv'));
fprintf('\n--- FR4 er from %.1f to %.1f: centre moves %.2f to %.2f GHz ---\n', ...
        er_list(1), er_list(end), max(T.centre_ghz), min(T.centre_ghz));
fprintf(' N   FBW    worst loss at 5.8 GHz over that er range\n');
for k = 1:numel(resp)
    m = T.order == resp(k).N & abs(T.fbw_pct - resp(k).fbw*100) < 1e-9;
    D.worst_il_tol_db(k) = max(T.il_5800_db(m));
    fprintf('%2d   %3.0f%%   %5.1f dB\n', resp(k).N, resp(k).fbw*100, D.worst_il_tol_db(k));
end

%% 3. Noise floor and range with each design (filter after the LNAs)
% Everything referred to the LNA input. The floor is the higher of
%   the detector floor pulled down by the LNA gain (and back up by the filter loss)
%   thermal noise in the filter's noise bandwidth: -174 + 10 log10(B) + NF
% Thermal noise goes through the filter at its passband peak, the signal at
% 5.8 GHz. So when the passband has drifted off 5.8 GHz, the signal loses
% (loss at 5.8 GHz - loss at the peak) against the noise.
floor_of = @(il, il_pk, bn) max(det_floor - g_lna + il, -174 + 10*log10(bn) + nf_lna + il - il_pk);
range_of = @(fl) prm.lambda/(4*pi) * 10.^((p_tx + 2*g_ant + g_array - board_db - fl)/20);
il_pk = arrayfun(@(r) -20*log10(max(abs(r.s21))), resp).';
D.floor_dbm = floor_of(D.il_5800_db, il_pk, D.noise_bw_mhz*1e6);
D.range_10db_margin_m = range_of(D.floor_dbm + 10);
D.floor_worst_tol_dbm = floor_of(D.worst_il_tol_db, il_pk, D.noise_bw_mhz*1e6);
D.range_worst_tol_10db_margin_m = range_of(D.floor_worst_tol_dbm + 10);
nofilt = floor_of(0, 0, lna_bw);
fprintf('\nWith %.1f dB of LNA gain, 0 dBm beacon, free space, 10 dB margin:\n', g_lna);
fprintf('  no filter:  floor %.0f dBm, range %.0f m\n', nofilt, range_of(nofilt + 10));
fprintf('              nominal board         worst er (4.2-4.7)\n');
for k = 1:height(D)
    fprintf('  N=%d %2.0f%%:   floor %.0f dBm, %4.0f m   floor %.0f dBm, %4.0f m\n', ...
            D.order(k), D.fbw_pct(k), D.floor_dbm(k), D.range_10db_margin_m(k), ...
            D.floor_worst_tol_dbm(k), D.range_worst_tol_10db_margin_m(k));
end
writetable(D, fullfile(repo, 'experiments', 'bandpass-filter-designs.csv'));

%% 4. EM: a printed coupled-line filter
if run_em
    sub = dielectric('Name', 'FR4', 'EpsilonR', er, 'LossTangent', tand, 'Thickness', h);
    cl  = filterCoupledLine('Substrate', sub, 'Height', h, 'FilterOrder', em_order);
    cl  = design(cl, f0, 'FilterType', 'Chebyshev', 'FBW', em_fbw*100, 'RippleFactor', ripple_db);
    cl.CoupledLineLength = cl.CoupledLineLength * em_scale;
    fprintf('\n--- Printed coupled-line filter, N=%d, FBW %.0f%%, lengths x%.3f ---\n', ...
            em_order, em_fbw*100, em_scale);
    fprintf('line widths   %s mm\n', sprintf('%.2f ', cl.CoupledLineWidth*1e3));
    fprintf('gaps          %s mm  (smallest gap sets what the mill/fab must hold)\n', ...
            sprintf('%.2f ', cl.CoupledLineSpacing*1e3));
    fprintf('line lengths  %s mm\n', sprintf('%.2f ', cl.CoupledLineLength*1e3));
    fprintf('EM sweep, %d frequencies (about 30 s each)...\n', numel(em_f));
    tic; sp = sparameters(cl, em_f); fprintf('  done in %.0f s\n', toc);
    e21 = squeeze(rfparam(sp, 2, 1));  e11 = squeeze(rfparam(sp, 1, 1));
    E = table(em_f(:)/1e9, 20*log10(abs(e21(:))), 20*log10(abs(e11(:))), ...
              'VariableNames', {'freq_ghz', 's21_db', 's11_db'});
    writetable(E, fullfile(repo, 'experiments', 'bandpass-filter-em.csv'));
    [~, ib] = max(E.s21_db);
    fprintf('best S21 %.1f dB at %.2f GHz; at 5.8 GHz: S21 %.1f dB, S11 %.1f dB\n', ...
            E.s21_db(ib), E.freq_ghz(ib), interp1(E.freq_ghz, E.s21_db, 5.8), ...
            interp1(E.freq_ghz, E.s11_db, 5.8));
    cmp = ladder_s21(em_f, f0, em_fbw, em_order, ripple_db, Qu);
end

%% Plot 1: responses
fig1 = figure('Name', 'Bandpass designs', 'Color', 'w', 'Position', [100 100 1200 440]);
theme(fig1, 'light');
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
fg = f / 1e9;
for N = orders
    ax = nexttile(tl); hold(ax, 'on');
    for k = find([resp.N] == N)
        plot(ax, fg, 20*log10(abs(resp(k).s21)), 'LineWidth', 1.4, ...
             'DisplayName', sprintf('FBW %.0f%%', resp(k).fbw*100));
    end
    xregion(ax, band(1)/1e9, band(2)/1e9, 'HandleVisibility', 'off');
    xline(ax, 2.44, ':', '2.4 GHz Wi-Fi', 'HandleVisibility', 'off');
    xline(ax, 5.18, ':', '5 GHz Wi-Fi', 'HandleVisibility', 'off', 'LabelHorizontalAlignment', 'left');
    xlim(ax, [2 9]); ylim(ax, [-60 0]); grid(ax, 'on');
    xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S21| (dB)');
    title(ax, sprintf('%d resonators', N)); legend(ax, 'Location', 'southwest');
end
title(tl, sprintf('0.1 dB Chebyshev bandpass on FR4 (Q_u = %.0f), circuit model (shaded: 5.8 GHz band)', Qu));
exportgraphics(fig1, fullfile(repo, 'results', 'bandpass_filter_response.png'), 'Resolution', 200);

%% Plot 2: tolerance and range
fig2 = figure('Name', 'Bandpass tolerance and range', 'Color', 'w', 'Position', [100 100 1200 440]);
theme(fig2, 'light');
tl2 = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl2); hold(ax, 'on');
for k = find([resp.N] == 3)
    m = T.order == 3 & abs(T.fbw_pct - resp(k).fbw*100) < 1e-9;
    plot(ax, T.epsilon_r(m), T.il_5800_db(m), '-o', 'LineWidth', 1.4, ...
         'DisplayName', sprintf('N=3, FBW %.0f%%', resp(k).fbw*100));
end
xline(ax, er, 'k:', 'HandleVisibility', 'off');
grid(ax, 'on'); xlabel(ax, 'actual FR4 \epsilon_r (dotted: design value)'); ylabel(ax, 'loss at 5.8 GHz (dB)');
title(ax, 'Board \epsilon_r moves the passband'); legend(ax, 'Location', 'north');
ax = nexttile(tl2);
lbl = [{'none'}; compose('N=%d %.0f%%', D.order, D.fbw_pct)];
bar(ax, categorical(lbl, lbl), [range_of(nofilt + 10) range_of(nofilt + 10); ...
                                D.range_10db_margin_m D.range_worst_tol_10db_margin_m]);
grid(ax, 'on'); ylabel(ax, 'range with 10 dB margin (m)');
ylim(ax, [0 1.3*max(D.range_10db_margin_m)]);
legend(ax, '\epsilon_r = 4.4', 'worst \epsilon_r in 4.2-4.7', 'Location', 'northwest');
title(ax, sprintf('Range, 0 dBm beacon, %.0f dB LNA gain, free space', g_lna));
exportgraphics(fig2, fullfile(repo, 'results', 'bandpass_filter_tolerance_range.png'), 'Resolution', 200);

%% Plot 3: EM vs circuit model
if run_em
    fig3 = figure('Name', 'Printed filter, EM', 'Color', 'w', 'Position', [100 100 760 440]);
    theme(fig3, 'light');
    ax = axes(fig3); hold(ax, 'on');
    plot(ax, E.freq_ghz, E.s21_db, '-o', 'LineWidth', 1.4, 'DisplayName', 'S21, EM');
    plot(ax, E.freq_ghz, E.s11_db, '-s', 'LineWidth', 1.4, 'DisplayName', 'S11, EM');
    plot(ax, em_f/1e9, 20*log10(abs(cmp)), '--', 'LineWidth', 1.4, 'DisplayName', 'S21, circuit model');
    xregion(ax, band(1)/1e9, band(2)/1e9, 'HandleVisibility', 'off');
    grid(ax, 'on'); xlabel(ax, 'frequency (GHz)'); ylabel(ax, 'dB'); ylim(ax, [-40 0]);
    legend(ax, 'Location', 'southwest');
    title(ax, sprintf('Printed coupled-line filter, N=%d, FBW %.0f%%, FR4 %.1f mm', em_order, em_fbw*100, h*1e3));
    exportgraphics(fig3, fullfile(repo, 'results', 'bandpass_filter_em.png'), 'Resolution', 200);
end
fprintf('Saved CSVs in experiments/ and plots in results/\n');

%% ------------------------------------------------------------------------
function S21 = ladder_s21(f, f0, fbw, N, ripple_db, Qu)
% Chebyshev bandpass ladder: series LC, shunt LC, series LC, ... between
% 50 ohm ends. Each resonator gets loss from Q_u. ABCD cascade per frequency.
z0 = 50;  w0 = 2*pi*f0;  w = 2*pi*f(:).';
g  = cheby_g(N, ripple_db);
A = ones(size(w)); B = zeros(size(w)); C = zeros(size(w)); Dd = ones(size(w));
for k = 1:N
    if mod(k, 2) == 1                       % series resonator
        L = g(k)*z0/(w0*fbw);  Cs = fbw/(w0*g(k)*z0);  R = w0*L/Qu;
        Z = R + 1j*w*L + 1./(1j*w*Cs);
        a = 1; b = Z; c = 0; d = 1;
    else                                    % shunt resonator
        Cp = g(k)/(w0*fbw*z0);  Lp = fbw*z0/(w0*g(k));  G = w0*Cp/Qu;
        Y = G + 1j*w*Cp + 1./(1j*w*Lp);
        a = 1; b = 0; c = Y; d = 1;
    end
    [A, B, C, Dd] = deal(A.*a + B.*c, A.*b + B.*d, C.*a + Dd.*c, C.*b + Dd.*d);
end
zl  = z0 * g(N+1);                          % load (1 for odd N)
S21 = 2*sqrt(z0/zl) ./ (A + B/zl + C*z0 + Dd*z0/zl);
S21 = reshape(S21, size(f));
end

function g = cheby_g(N, ripple_db)
% Chebyshev lowpass prototype values g1..g(N+1) (Matthaei, Pozar 8.3).
bb = log(coth(ripple_db/17.37));  gam = sinh(bb/(2*N));
a  = sin((2*(1:N) - 1)*pi/(2*N));
b  = gam^2 + sin((1:N)*pi/N).^2;
g  = zeros(1, N+1);  g(1) = 2*a(1)/gam;
for k = 2:N, g(k) = 4*a(k-1)*a(k) / (b(k-1)*g(k-1)); end
if mod(N, 2) == 1, g(N+1) = 1; else, g(N+1) = coth(bb/4)^2; end
end

function w = width_for_z0(z0, er, h, t, f0)
% Trace width that gives the wanted impedance (solve getZ0 = z0).
zf = @(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er), f0) - z0;
w  = fzero(zf, [0.2*h 5*h]);
end

function b = phase_const(mk, er, f0)
% Phase constant (rad/m) from the S21 phase of a short line.
L  = 1e-3;
sp = sparameters(mk(er, L), f0);
b  = -angle(rfparam(sp, 2, 1)) / L;
end
