%% 2-bit switched-line phase shifter: line lengths and S-parameters
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% One phase shifter sits behind each antenna. It is two 1-bit stages in a row:
%
%   in -> SPDT -+- reference line -+- SPDT -> SPDT -+- reference line -+- SPDT -> out
%               +- ref + 90 deg   -+                +- ref + 180 deg  -+
%
% Each stage picks the short or the long path. The long path is longer by
% exactly the phase we want (90 or 180 deg at 5.8 GHz), so the four states
% give 0 / 90 / 180 / 270 deg. 4 switches per antenna, 16 for the 2x2.
%
% This script answers four questions:
%   1. How wide is a 50 ohm trace on our board, and how long is each line?
%   2. What do the four states look like as S-parameters: S21 (loss and
%      phase through it) and S11 (how much bounces back)?
%   3. How good is it across the 5.725-5.875 GHz band, not just at 5.8 GHz?
%      (A delay line gives the right phase at one frequency only.)
%   4. How much do board tolerances matter: FR4's dielectric constant
%      varies between batches, and an in-house mill cuts lines a little
%      long or short.
%
% Models: microstrip lines from RF Toolbox (txlineMicrostrip, with loss).
% The switch is a simple 2-port: fixed loss, a small reflection, and a small
% leak through the path that is switched off. Pads, tapers, bends and the
% open stub left by the off path are NOT modelled; that needs an EM sim
% (RF PCB Toolbox) or a VNA measurement of the real board.
%
% Output:  experiments/phase-shifter-lines.csv
%          experiments/phase-shifter-states.csv
%          experiments/phase-shifter-tolerance.csv
%          results/phase_shifter_sparams.png
%          results/phase_shifter_tolerance.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Settings (assumptions: replace with the in-house board's real numbers)
er        = 4.4;       % FR4 dielectric constant (datasheets: 4.2-4.7)
tand      = 0.02;      % FR4 loss tangent
h         = 1.6e-3;    % board thickness (m)
t_cu      = 35e-6;     % 1 oz copper
sigma_cu  = 5.8e7;     % copper conductivity (S/m)
L_ref     = 5e-3;      % reference (short) path length (m), set by pad layout
sw_il_db  = 0.65;      % SKY13587 insertion loss per switch, near 6 GHz
sw_rl_db  = 15;        % switch return loss (assumed)
sw_iso_db = 22;        % switch isolation (leak through the off path)
bits      = [90 180];  % phase of each stage's long path (deg)
f0        = prm.f;      % 5.8 GHz
band      = [5.725e9 5.875e9];       % 5.8 GHz ISM band
f         = linspace(5.0e9, 6.6e9, 161);
er_list   = 4.2:0.1:4.7;             % tolerance sweep
dL_list   = (-0.3:0.1:0.3) * 1e-3;   % line length error (m)

%% 1. 50 ohm width, guided wavelength, line lengths
w50  = width_for_z0(50, er, h, t_cu, f0);
line = @(L, epsr) txlineMicrostrip('Width', w50, 'Height', h, 'Thickness', t_cu, ...
          'EpsilonR', epsr, 'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
beta  = phase_const(line, er, f0);              % rad/m at 5.8 GHz
lam_g = 2*pi / beta;
eeff  = (prm.lambda / lam_g)^2;
dL    = deg2rad(bits) / beta;                   % extra length for 90 and 180 deg

fprintf('--- Board: FR4 er=%.1f, h=%.1f mm ---\n', er, h*1e3);
fprintf('50 ohm trace width        %.2f mm\n', w50*1e3);
fprintf('effective er              %.2f\n', eeff);
fprintf('guided wavelength         %.2f mm  (free space %.2f mm)\n', lam_g*1e3, prm.lambda*1e3);
fprintf('90 deg  stage: long path  %.2f mm  (ref %.1f + %.2f)\n', (L_ref+dL(1))*1e3, L_ref*1e3, dL(1)*1e3);
fprintf('180 deg stage: long path  %.2f mm  (ref %.1f + %.2f)\n', (L_ref+dL(2))*1e3, L_ref*1e3, dL(2)*1e3);
fprintf('1 mm of line = %.1f deg at 5.8 GHz\n', rad2deg(beta)*1e-3);
for hh = [0.8e-3 1.6e-3]
    fprintf('  (for reference: 50 ohm on %.1f mm FR4 is %.2f mm wide)\n', hh*1e3, ...
            width_for_z0(50, er, hh, t_cu, f0)*1e3);
end
writetable(table(er, h*1e3, w50*1e3, eeff, lam_g*1e3, L_ref*1e3, (L_ref+dL(1))*1e3, (L_ref+dL(2))*1e3, ...
    'VariableNames', {'epsilon_r', 'height_mm', 'width_50ohm_mm', 'epsilon_eff', 'guided_lambda_mm', ...
    'ref_line_mm', 'line_90_mm', 'line_180_mm'}), fullfile(repo, 'experiments', 'phase-shifter-lines.csv'));

%% 2. S-parameters of the four states
sw = switch_sparams(f, sw_il_db, sw_rl_db);
states = [0 0; 1 0; 0 1; 1 1];                   % [90-bit 180-bit]
S = cell(4, 1);
for s = 1:4
    S{s} = shifter(states(s, :), line, er, L_ref, dL, sw, f, sw_iso_db);
end
s21 = cellfun(@(x) rfparam(x, 2, 1), S, 'UniformOutput', false);
s11 = cellfun(@(x) rfparam(x, 1, 1), S, 'UniformOutput', false);
ref = s21{1};
[~, i0] = min(abs(f - f0));
inb = f >= band(1) & f <= band(2);

rows = {};
fprintf('\n--- The four states at 5.8 GHz (phase relative to state 0) ---\n');
fprintf('state  target   actual   error   loss     S11     | worst phase error in band\n');
for s = 1:4
    tgt   = states(s, :) * bits.';
    rel   = rad2deg(-angle(s21{s} ./ ref));   % phase delay, positive
    rel   = mod(rel + 1e-9, 360);  rel(rel > 315) = rel(rel > 315) - 360;   % keep 0 near 0
    err   = rel - tgt;
    il    = -20*log10(abs(s21{s}(i0)));
    rl    = 20*log10(abs(s11{s}(i0)));
    werr  = max(abs(err(inb)));
    fprintf('  %d    %4d     %6.1f   %+5.1f   %4.2f dB  %5.1f dB  | %4.1f deg\n', ...
            s-1, tgt, rel(i0), err(i0), il, rl, werr);
    rows(end+1, :) = {s-1, tgt, rel(i0), err(i0), il, rl, werr}; %#ok<SAGROW>
end
T = cell2table(rows, 'VariableNames', {'state', 'target_deg', 'phase_deg', 'error_deg', ...
    'insertion_loss_db', 's11_db', 'worst_error_in_band_deg'});
writetable(T, fullfile(repo, 'experiments', 'phase-shifter-states.csv'));
fprintf('loss spread between states: %.2f dB\n', max(T.insertion_loss_db) - min(T.insertion_loss_db));

%% 3-4. Tolerances: wrong er, lines cut long or short
% The lengths stay as designed for er = 4.4; the board is what changes.
rowsT = {};
for e = er_list
    bt = phase_const(line, e, f0);
    for d = dL_list
        % a length error d shifts each long path by d relative to its reference
        ph = rad2deg(bt * (dL + d));
        rowsT(end+1, :) = {e, d*1e3, ph(1) - 90, ph(2) - 180, ph(1) + ph(2) - 270}; %#ok<SAGROW>
    end
end
TT = cell2table(rowsT, 'VariableNames', {'epsilon_r', 'length_error_mm', 'err_90_deg', ...
                                         'err_180_deg', 'err_270_deg'});
writetable(TT, fullfile(repo, 'experiments', 'phase-shifter-tolerance.csv'));
z = TT.length_error_mm == 0;
fprintf('\n--- Tolerance: phase error of the 270 deg state ---\n');
fprintf('er from %.1f to %.1f (lengths exact):  %+.1f to %+.1f deg\n', er_list(1), er_list(end), ...
        TT.err_270_deg(find(z, 1)), TT.err_270_deg(find(z, 1, 'last')));
e44 = abs(TT.epsilon_r - er) < 1e-9;
fprintf('length error -0.3 to +0.3 mm (er exact):  %+.1f to %+.1f deg (per path: %.1f deg per 0.1 mm)\n', ...
        TT.err_270_deg(find(e44, 1)), TT.err_270_deg(find(e44, 1, 'last')), rad2deg(beta)*1e-4);

%% Plot 1: S-parameters
names = {'00: 0\circ', '01: 90\circ', '10: 180\circ', '11: 270\circ'};
fig1 = figure('Name', 'Phase shifter S-parameters', 'Color', 'w', 'Position', [100 100 1200 420]);
theme(fig1, 'light');
tl = tiledlayout(fig1, 1, 3, 'TileSpacing', 'compact');
fg = f / 1e9;

ax = nexttile(tl); hold(ax, 'on');
for s = 1:4
    rel = rad2deg(-unwrap(angle(s21{s} ./ ref)));
    tgt = states(s, :) * bits.';
    rel = rel - 360*round((rel(i0) - tgt)/360);   % show 270, not -90
    plot(ax, fg, rel, 'LineWidth', 1.4);
end
for tgt = [0 90 180 270], yline(ax, tgt, ':', 'HandleVisibility', 'off'); end
xregion(ax, band(1)/1e9, band(2)/1e9, 'HandleVisibility', 'off');
grid(ax, 'on'); xlabel(ax, 'frequency (GHz)'); ylabel(ax, 'phase delay vs state 00 (deg)');
title(ax, 'Phase of each state'); legend(ax, names, 'Location', 'northwest');

ax = nexttile(tl); hold(ax, 'on');
for s = 1:4, plot(ax, fg, 20*log10(abs(s21{s})), 'LineWidth', 1.4); end
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S21| (dB)');
title(ax, 'Loss through it (S21)'); legend(ax, names, 'Location', 'southwest');

ax = nexttile(tl); hold(ax, 'on');
for s = 1:4, plot(ax, fg, 20*log10(abs(s11{s})), 'LineWidth', 1.4); end
yline(ax, -10, 'r--', '-10 dB', 'LabelHorizontalAlignment', 'left');
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); xlabel(ax, 'frequency (GHz)'); ylabel(ax, '|S11| (dB)');
title(ax, 'Reflected back (S11)'); legend(ax, names, 'Location', 'southwest');
title(tl, sprintf('2-bit switched-line phase shifter, FR4 %.1f mm, switch %.2f dB / %d dB isolation (shaded: 5.8 GHz band)', ...
      h*1e3, sw_il_db, sw_iso_db));
exportgraphics(fig1, fullfile(repo, 'results', 'phase_shifter_sparams.png'), 'Resolution', 200);

%% Plot 2: tolerance
fig2 = figure('Name', 'Phase shifter tolerance', 'Color', 'w', 'Position', [100 100 1000 400]);
theme(fig2, 'light');
tl2 = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl2); hold(ax, 'on');
plot(ax, TT.epsilon_r(z), TT.err_90_deg(z), '-o', TT.epsilon_r(z), TT.err_180_deg(z), '-s', ...
     TT.epsilon_r(z), TT.err_270_deg(z), '-^', 'LineWidth', 1.4);
xline(ax, er, 'k:', 'design');
grid(ax, 'on'); xlabel(ax, 'actual FR4 \epsilon_r'); ylabel(ax, 'phase error (deg)');
title(ax, 'Board dielectric differs from 4.4'); legend(ax, '90\circ', '180\circ', '270\circ', 'Location', 'northwest');
ax = nexttile(tl2); hold(ax, 'on');
plot(ax, TT.length_error_mm(e44), TT.err_90_deg(e44), '-o', TT.length_error_mm(e44), TT.err_180_deg(e44), '-s', ...
     TT.length_error_mm(e44), TT.err_270_deg(e44), '-^', 'LineWidth', 1.4);
grid(ax, 'on'); xlabel(ax, 'every long path cut this much too long (mm)'); ylabel(ax, 'phase error (deg)');
title(ax, 'Lines milled long or short'); legend(ax, '90\circ', '180\circ', '270\circ', 'Location', 'northwest');
title(tl2, 'How much board tolerances move the phase at 5.8 GHz');
exportgraphics(fig2, fullfile(repo, 'results', 'phase_shifter_tolerance.png'), 'Resolution', 200);
fprintf('Saved three CSVs in experiments/ and two plots in results/\n');

%% ------------------------------------------------------------------------
function w = width_for_z0(z0, er, h, t, f0)
% Trace width that gives the wanted impedance (solve getZ0 = z0).
zf = @(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er), f0) - z0;
w  = fzero(zf, [0.2*h 5*h]);
end

function b = phase_const(line, er, f0)
% Phase constant (rad/m) from the S21 phase of a short line.
L  = 1e-3;
sp = sparameters(line(L, er), f0);
b  = -angle(rfparam(sp, 2, 1)) / L;
end

function sp = switch_sparams(f, il_db, rl_db)
% One switch path in the ON state: fixed loss, matched-ish both sides.
n = numel(f);
a = 10^(-il_db/20);  g = 10^(-rl_db/20);
S = zeros(2, 2, n);
S(1,1,:) = g;  S(2,2,:) = g;  S(2,1,:) = a;  S(1,2,:) = a;
sp = sparameters(S, f);
end

function sp = shifter(state, line, er, L_ref, dL, sw, f, iso_db)
% Two stages; each stage = switch, chosen line, switch. A small leak through
% the off path (two switch isolations) is added to S21.
leak = 10^(-2*iso_db/20);
stages = cell(1, 2);
for k = 1:2
    L_on  = L_ref + state(k) * dL(k);
    L_off = L_ref + (1 - state(k)) * dL(k);
    on  = cascadesparams(sw, sparameters(line(L_on, er), f), sw);
    off = sparameters(line(L_off, er), f);
    S = on.Parameters;
    S(2,1,:) = S(2,1,:) + leak * off.Parameters(2,1,:);
    S(1,2,:) = S(2,1,:);
    stages{k} = sparameters(S, f);
end
sp = cascadesparams(stages{1}, stages{2});
end
