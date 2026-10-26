%% 2-way Wilkinson divider/combiner at 5.8 GHz on 1.6 mm FR4
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Three of these in a tree make the 4-way combiner behind the phase
% shifters. Each one is
%
%                  lambda/4 arm, 70.7 ohm
%                ┌────────────────────────┐── port 2 (50 ohm)
%   port 1 ──────┤                       [R] 100 ohm
%   (50 ohm)     └────────────────────────┘── port 3 (50 ohm)
%                  lambda/4 arm, 70.7 ohm
%
% Used as a combiner, signals go in at ports 2 and 3 and out at port 1.
% In phase, all the power comes out of port 1; out of phase, the
% difference is burnt in the resistor. That is what keeps the four antenna
% paths from pulling on each other when a switch changes.
%
% This script answers four questions:
%   1. How wide and how long are the lines on our board?
%   2. What do S11, S21/S31, S22 and the isolation S23 look like across
%      the band, and how much does FR4 add to the ideal 3 dB split?
%   3. What do real parts do: the 100 ohm resistor's own inductance, a 5%
%      resistor, arms that come out unequal, and FR4's er spread?
%   4. Does a printed one behave (EM, RF PCB Toolbox wilkinsonSplitter)?
%      The toolbox's own design() uses 3/4-wavelength arms on this board;
%      we compare that with a true quarter-wave version.
%
% Models:
%   Parts 1-3: each arm is a lossy microstrip line (RF Toolbox
%     txlineMicrostrip). The two arms and the resistor are joined by nodal
%     analysis (Y matrices), then converted to 3-port S-parameters.
%     T-junction, bends and pads are NOT modelled.
%   Part 4: wilkinsonSplitter (rectangular shape), EM solver, a few to
%     30 s per frequency. Set run_em = false to skip it.
%
% Output:  experiments/wilkinson-lines.csv
%          experiments/wilkinson-sparams.csv
%          experiments/wilkinson-tolerance.csv
%          experiments/wilkinson-em.csv              (if run_em)
%          results/wilkinson_sparams.png
%          results/wilkinson_tolerance.png
%          results/wilkinson_em.png                  (if run_em)

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Settings (same board as phase_shifter_2bit.m and bandpass_filter.m)
er        = 4.4;       % FR4 dielectric constant (datasheets: 4.2-4.7)
tand      = 0.02;      % FR4 loss tangent
h         = 1.6e-3;    % board thickness (m)
t_cu      = 35e-6;     % 1 oz copper
sigma_cu  = 5.8e7;     % copper conductivity (S/m)
z0        = 50;
R         = 100;       % isolation resistor (2*z0)
f0        = prm.f;     % 5.8 GHz
band      = [5.725e9 5.875e9];
f         = linspace(4.0e9, 8.0e9, 401);
lr_list   = [0 0.3 0.6 1.0] * 1e-9;   % resistor series inductance (H); 0402 is ~0.3-0.6 nH
r_tol     = 0.05;                     % resistor tolerance
dl_list   = (-0.4:0.1:0.4) * 1e-3;    % arm 2 longer than arm 3 by this (m)
er_list   = 4.2:0.1:4.7;

% EM (Part 4)
run_em    = true;
em_f      = (4.8:0.25:6.8) * 1e9;
em_r_len  = 1.0e-3;    % resistor gap: 0402 body is 1.0 mm long

%% 1. Widths and the quarter-wave length
w50  = width_for_z0(z0, er, h, t_cu, f0);
w70  = width_for_z0(z0*sqrt(2), er, h, t_cu, f0);
mk   = @(w, epsr, L) txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t_cu, ...
          'EpsilonR', epsr, 'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
b70  = phase_const(@(e, L) mk(w70, e, L), er, f0);
eeff = (b70 * prm.lambda / (2*pi))^2;
Lq   = (pi/2) / b70;                     % quarter wave
fprintf('--- Board: FR4 er=%.1f, h=%.1f mm ---\n', er, h*1e3);
fprintf('50 ohm width        %.2f mm\n', w50*1e3);
fprintf('70.7 ohm width      %.2f mm   (effective er %.2f)\n', w70*1e3, eeff);
fprintf('quarter-wave arm    %.2f mm   (3/4 wave: %.2f mm)\n', Lq*1e3, 3*Lq*1e3);
writetable(table(er, h*1e3, w50*1e3, w70*1e3, eeff, Lq*1e3, 3*Lq*1e3, R, ...
    'VariableNames', {'epsilon_r', 'height_mm', 'width_50ohm_mm', 'width_70ohm_mm', ...
    'epsilon_eff_70ohm', 'arm_quarter_wave_mm', 'arm_three_quarter_wave_mm', 'resistor_ohm'}), ...
    fullfile(repo, 'experiments', 'wilkinson-lines.csv'));

%% 2. S-parameters: quarter-wave vs three-quarter-wave arms
arm = @(e, L) sparameters(mk(w70, e, L), f);
Sq  = wilk_s(f, arm(er, Lq),   arm(er, Lq),   R, 0);
S3  = wilk_s(f, arm(er, 3*Lq), arm(er, 3*Lq), R, 0);
inb = f >= band(1) & f <= band(2);
[~, i0] = min(abs(f - f0));
rows = {};
fprintf('\n--- Ideal parts, lossy FR4 lines (worst over 5.725-5.875 GHz) ---\n');
fprintf('arms      S21 @5.8   excess loss   S11      S22      isolation S23   -10 dB S11 bandwidth\n');
for c = {{'quarter', Sq}, {'three-quarter', S3}}
    nm = c{1}{1};  S = c{1}{2};
    m  = metrics(S, f, inb, i0);
    fprintf('%-13s %5.2f dB   %4.2f dB     %5.1f dB %5.1f dB   %5.1f dB        %4.0f MHz\n', ...
            nm, m.s21, m.excess, m.s11, m.s22, m.s23, m.bw11/1e6);
    rows(end+1, :) = {nm, m.s21, m.excess, m.s11, m.s22, m.s23, m.bw11/1e6}; %#ok<SAGROW>
end
writetable(cell2table(rows, 'VariableNames', {'arms', 's21_5800_db', 'excess_loss_db', ...
    'worst_s11_db', 'worst_s22_db', 'worst_isolation_db', 's11_bandwidth_mhz'}), ...
    fullfile(repo, 'experiments', 'wilkinson-sparams.csv'));

%% 3. Real parts: resistor inductance, resistor tolerance, unequal arms, er
rowsT = {};
fprintf('\n--- Quarter-wave arms, one thing wrong at a time (worst in band) ---\n');
fprintf('what                  S11      S23 isolation   |S21|-|S31|   phase(S21)-phase(S31)\n');
cases = {};
for lr = lr_list, cases(end+1, :) = {sprintf('resistor L %.1f nH', lr*1e9), er, R, lr, 0}; end %#ok<SAGROW>
for rr = R*[1-r_tol 1+r_tol], cases(end+1, :) = {sprintf('resistor %.0f ohm', rr), er, rr, 0, 0}; end %#ok<SAGROW>
for dl = dl_list(dl_list ~= 0), cases(end+1, :) = {sprintf('arm 2 %+.1f mm', dl*1e3), er, R, 0, dl}; end %#ok<SAGROW>
for e = er_list(abs(er_list - er) > 1e-9), cases(end+1, :) = {sprintf('board er %.1f', e), e, R, 0, 0}; end %#ok<SAGROW>
for k = 1:size(cases, 1)
    [nm, e, rr, lr, dl] = cases{k, :};
    S = wilk_s(f, arm(e, Lq + dl), arm(e, Lq), rr, lr);
    m = metrics(S, f, inb, i0);
    fprintf('%-20s %5.1f dB   %5.1f dB       %5.2f dB      %+5.1f deg\n', nm, m.s11, m.s23, m.amp_imb, m.ph_imb);
    rowsT(end+1, :) = {nm, e, rr, lr*1e9, dl*1e3, m.s11, m.s23, m.amp_imb, m.ph_imb}; %#ok<SAGROW>
end
T = cell2table(rowsT, 'VariableNames', {'case', 'epsilon_r', 'resistor_ohm', 'resistor_nH', ...
    'arm_error_mm', 'worst_s11_db', 'worst_isolation_db', 'amp_imbalance_db', 'phase_imbalance_deg'});
writetable(T, fullfile(repo, 'experiments', 'wilkinson-tolerance.csv'));

%% 4. EM: printed splitters from RF PCB Toolbox
if run_em
    sub = dielectric('Name', 'FR4', 'EpsilonR', er, 'LossTangent', tand, 'Thickness', h);
    % Rectangular shape: in the Circular shape the resistor did not load the
    % arms in EM (S22 and S23 both sat near -6 dB, a plain T-junction).
    tb  = design(wilkinsonSplitter('Substrate', sub, 'Height', h, 'Shape', 'Rectangular'), f0);
    qw  = copy(tb);                      % handle object: copy, don't alias
    qw.PortLineWidth = w50;  qw.SplitLineWidth = w70;
    qw.SplitLineLength = Lq; qw.ResistorLength = em_r_len;
    em = {'toolbox design()', tb; 'quarter-wave', qw};
    E = table();
    fprintf('\n--- EM, %d frequencies each (about 30 s per frequency) ---\n', numel(em_f));
    for k = 1:2
        o = em{k, 2};
        fprintf('%s: arm %.2f mm long, %.2f mm wide, resistor gap %.1f mm\n', em{k, 1}, ...
                o.SplitLineLength*1e3, o.SplitLineWidth*1e3, o.ResistorLength*1e3);
        tic; sp = sparameters(o, em_f); fprintf('  solved in %.0f s\n', toc);
        P = sp.Parameters;  db = @(i, j) 20*log10(abs(squeeze(P(i, j, :))));
        Ek = table(repmat(string(em{k, 1}), numel(em_f), 1), em_f(:)/1e9, db(2,1), db(3,1), ...
                   db(1,1), db(2,2), db(2,3), 'VariableNames', ...
                   {'design', 'freq_ghz', 's21_db', 's31_db', 's11_db', 's22_db', 's23_db'});
        E = [E; Ek]; %#ok<AGROW>
        fprintf('  at 5.8 GHz: S21 %.2f dB, S31 %.2f dB, S11 %.1f dB, S22 %.1f dB, S23 %.1f dB\n', ...
                interp1(Ek.freq_ghz, Ek.s21_db, 5.8), interp1(Ek.freq_ghz, Ek.s31_db, 5.8), ...
                interp1(Ek.freq_ghz, Ek.s11_db, 5.8), interp1(Ek.freq_ghz, Ek.s22_db, 5.8), ...
                interp1(Ek.freq_ghz, Ek.s23_db, 5.8));
    end
    writetable(E, fullfile(repo, 'experiments', 'wilkinson-em.csv'));
end

%% Plot 1: S-parameters, quarter vs three-quarter arms
fig1 = figure('Name', 'Wilkinson S-parameters', 'Color', 'w', 'Position', [100 100 1200 420]);
theme(fig1, 'light');
tl = tiledlayout(fig1, 1, 3, 'TileSpacing', 'compact');
fg = f/1e9;  dbs = @(S, i, j) 20*log10(abs(squeeze(S(i, j, :))));
ax = nexttile(tl); hold(ax, 'on');
plot(ax, fg, dbs(Sq, 2, 1), 'LineWidth', 1.4); plot(ax, fg, dbs(S3, 2, 1), '--', 'LineWidth', 1.4);
yline(ax, -10*log10(2), 'k:', 'ideal -3.01 dB', 'LabelHorizontalAlignment', 'left');
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); ylim(ax, [-5 -2.5]); xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S21| = |S31| (dB)');
title(ax, 'Split (each output)'); legend(ax, '\lambda/4 arms', '3\lambda/4 arms', 'Location', 'south');
ax = nexttile(tl); hold(ax, 'on');
plot(ax, fg, dbs(Sq, 1, 1), 'LineWidth', 1.4); plot(ax, fg, dbs(S3, 1, 1), '--', 'LineWidth', 1.4);
plot(ax, fg, dbs(Sq, 2, 2), 'LineWidth', 1.4); plot(ax, fg, dbs(S3, 2, 2), '--', 'LineWidth', 1.4);
yline(ax, -10, 'r--', '-10 dB', 'LabelHorizontalAlignment', 'left');
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); ylim(ax, [-50 0]); xlabel(ax, 'frequency (GHz)'); ylabel(ax, 'dB');
title(ax, 'Match'); legend(ax, 'S11, \lambda/4', 'S11, 3\lambda/4', 'S22, \lambda/4', 'S22, 3\lambda/4', 'Location', 'south');
ax = nexttile(tl); hold(ax, 'on');
plot(ax, fg, dbs(Sq, 2, 3), 'LineWidth', 1.4); plot(ax, fg, dbs(S3, 2, 3), '--', 'LineWidth', 1.4);
yline(ax, -20, 'r--', '-20 dB', 'LabelHorizontalAlignment', 'left');
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); ylim(ax, [-50 0]); xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S23| (dB)');
title(ax, 'Isolation between inputs'); legend(ax, '\lambda/4 arms', '3\lambda/4 arms', 'Location', 'south');
title(tl, sprintf('2-way Wilkinson, FR4 %.1f mm, arms %.2f mm wide, circuit model (shaded: 5.8 GHz band)', h*1e3, w70*1e3));
exportgraphics(fig1, fullfile(repo, 'results', 'wilkinson_sparams.png'), 'Resolution', 200);

%% Plot 2: tolerances
fig2 = figure('Name', 'Wilkinson tolerances', 'Color', 'w', 'Position', [100 100 1200 420]);
theme(fig2, 'light');
tl2 = tiledlayout(fig2, 1, 3, 'TileSpacing', 'compact');
ax = nexttile(tl2); hold(ax, 'on');
for lr = lr_list
    plot(ax, fg, dbs(wilk_s(f, arm(er, Lq), arm(er, Lq), R, lr), 2, 3), 'LineWidth', 1.4, ...
         'DisplayName', sprintf('%.1f nH', lr*1e9));
end
yline(ax, -20, 'r--', 'HandleVisibility', 'off'); xregion(ax, band(1)/1e9, band(2)/1e9, 'HandleVisibility', 'off');
grid(ax, 'on'); ylim(ax, [-50 0]); xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S23| (dB)');
title(ax, 'Resistor inductance vs isolation'); legend(ax, 'Location', 'south');
ax = nexttile(tl2);
a = T.resistor_nH == 0 & T.resistor_ohm == R & abs(T.epsilon_r - er) < 1e-9;   % arm cases + nominal
[dlx, o] = sort(T.arm_error_mm(a));  ph = T.phase_imbalance_deg(a);
plot(ax, dlx, ph(o), '-o', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'arm 2 longer than arm 3 (mm)'); ylabel(ax, 'phase(S21) - phase(S31), worst in band (deg)');
title(ax, 'Unequal arms');
ax = nexttile(tl2); hold(ax, 'on');
b = T.arm_error_mm == 0 & T.resistor_nH == 0 & T.resistor_ohm == R;
[ex, o] = sort(T.epsilon_r(b));  s11 = T.worst_s11_db(b);  s23 = T.worst_isolation_db(b);
plot(ax, ex, s11(o), '-o', ex, s23(o), '-s', 'LineWidth', 1.4);
xline(ax, er, 'k:', 'HandleVisibility', 'off');
grid(ax, 'on'); xlabel(ax, 'actual FR4 \epsilon_r (dotted: design)'); ylabel(ax, 'worst in band (dB)');
title(ax, 'Board \epsilon_r'); legend(ax, 'S11', 'S23 isolation', 'Location', 'north');
title(tl2, 'Quarter-wave Wilkinson: what real parts do');
exportgraphics(fig2, fullfile(repo, 'results', 'wilkinson_tolerance.png'), 'Resolution', 200);

%% Plot 3: EM
if run_em
    fig3 = figure('Name', 'Wilkinson EM', 'Color', 'w', 'Position', [100 100 1200 440]);
    theme(fig3, 'light');
    tl3 = tiledlayout(fig3, 1, 2, 'TileSpacing', 'compact');
    for k = 1:2
        ax = nexttile(tl3); hold(ax, 'on');
        Ek = E(E.design == em{k, 1}, :);
        plot(ax, Ek.freq_ghz, Ek.s21_db, '-o', Ek.freq_ghz, Ek.s31_db, '-x', Ek.freq_ghz, Ek.s11_db, '-s', ...
             Ek.freq_ghz, Ek.s22_db, '-^', Ek.freq_ghz, Ek.s23_db, '-d', 'LineWidth', 1.3);
        xregion(ax, band(1)/1e9, band(2)/1e9, 'HandleVisibility', 'off');
        grid(ax, 'on'); ylim(ax, [-45 0]); xlabel(ax, 'frequency (GHz)'); ylabel(ax, 'dB');
        title(ax, sprintf('%s: arms %.1f mm', em{k, 1}, em{k, 2}.SplitLineLength*1e3));
        legend(ax, 'S21', 'S31', 'S11', 'S22', 'S23', 'Location', 'southwest');
    end
    title(tl3, sprintf('Printed Wilkinson, EM (RF PCB Toolbox), FR4 %.1f mm', h*1e3));
    exportgraphics(fig3, fullfile(repo, 'results', 'wilkinson_em.png'), 'Resolution', 200);
end
fprintf('Saved CSVs in experiments/ and plots in results/\n');

%% ------------------------------------------------------------------------
function S = wilk_s(f, armA, armB, R, Lr)
% Join two arms (port 1 to port 2, port 1 to port 3) and a resistor between
% ports 2 and 3, by adding admittances. Returns 3 x 3 x n S-parameters, 50 ohm.
z0 = 50;  n = numel(f);
YA = s2y(armA.Parameters, z0);  YB = s2y(armB.Parameters, z0);
S  = zeros(3, 3, n);
for k = 1:n
    yr = 1 / (R + 1j*2*pi*f(k)*Lr);
    A = YA(:, :, k);  B = YB(:, :, k);
    Y = [A(1,1) + B(1,1), A(1,2),          B(1,2);
         A(2,1),          A(2,2) + yr,     -yr;
         B(2,1),          -yr,             B(2,2) + yr];
    S(:, :, k) = (eye(3) - z0*Y) / (eye(3) + z0*Y);
end
end

function m = metrics(S, f, inb, i0)
% Worst-in-band numbers. Imbalance is between the two outputs.
d = @(i, j) 20*log10(abs(squeeze(S(i, j, :))));
s21 = squeeze(S(2, 1, :));  s31 = squeeze(S(3, 1, :));
m.s21     = d(2, 1);  m.s21 = m.s21(i0);
m.excess  = -m.s21 - 10*log10(2);
s11 = d(1, 1);  s22 = max(d(2, 2), d(3, 3));  s23 = d(2, 3);
m.s11     = max(s11(inb));
m.s22     = max(s22(inb));
m.s23     = max(s23(inb));
amp = abs(20*log10(abs(s21 ./ s31)));   ph = rad2deg(angle(s21 ./ s31));
m.amp_imb = max(amp(inb));
[~, j]    = max(abs(ph(inb)));  phb = ph(inb);  m.ph_imb = phb(j);
ok        = d(1, 1)' < -10;
m.bw11    = bandwidth_around(f, ok, i0);
end

function bw = bandwidth_around(f, ok, i0)
% Width of the continuous run of 'ok' that contains index i0.
if ~ok(i0), bw = 0; return; end
lo = i0; while lo > 1 && ok(lo - 1), lo = lo - 1; end
hi = i0; while hi < numel(f) && ok(hi + 1), hi = hi + 1; end
bw = f(hi) - f(lo);
end

function w = width_for_z0(z0, er, h, t, f0)
% Trace width that gives the wanted impedance (solve getZ0 = z0).
zf = @(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er), f0) - z0;
w  = fzero(zf, [0.05*h 5*h]);
end

function b = phase_const(mk, er, f0)
% Phase constant (rad/m) from the S21 phase of a short line. The S-parameters
% are taken in the line's own impedance: a 70.7 ohm line seen from 50 ohm
% ports has an S21 phase that is NOT beta*L, which put the first version of
% this script 5% off frequency.
L  = 1e-3;
ln = mk(er, L);
sp = sparameters(ln, f0, getZ0(ln, f0));
b  = -angle(rfparam(sp, 2, 1)) / L;
end
