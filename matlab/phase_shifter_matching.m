%% Fixing the return loss of the 90 and 270 deg states
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% phase_shifter_2bit.m gives about -8 dB return loss for states 1 and 3,
% against our 10 dB target (hardware/requirements.md, R6). Every switch
% reflects a little. Whether those reflections add up or cancel depends on
% the trace lengths between the switches, not on the phase difference we
% want. So we can add the same length to both paths of a stage (the phase
% step does not change) and pick lengths where the reflections cancel.
%
% Two lengths are free:
%   L_ref : the short path of each stage (both paths get the same extra)
%   L_mid : the trace joining the 90 deg stage to the 180 deg stage
% Both have to be at least 3 mm for the switch pads.
%
% We keep layouts with a worst return loss of -12 dB or better over the four
% states and the 5.8 GHz band, then take the shortest one (least loss).
% The first sim put the two stages back to back; here the joint is at least
% 3 mm, so its "original layout" row reads better than the -8 dB there.
%
% Output:  experiments/phase-shifter-matching.csv  (the whole sweep)
%          experiments/phase-shifter-states-matched.csv  (the chosen lengths)
%          results/phase_shifter_matching.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Board and switch, same numbers as phase_shifter_2bit.m
er = 4.4;  tand = 0.02;  h = 1.6e-3;  t_cu = 35e-6;  sigma_cu = 5.8e7;
sw_il_db = 0.65;  sw_rl_db = 15;  sw_iso_db = 22;
bits = [90 180];
f0   = prm.f;
band = [5.725e9 5.875e9];
f    = linspace(5.6e9, 6.0e9, 41);
inb  = f >= band(1) & f <= band(2);

L_ref_list = (3:0.5:12) * 1e-3;
L_mid_list = (3:0.5:16) * 1e-3;

w50  = fzero(@(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er), f0) - 50, ...
             [0.2*h 5*h]);
line = @(L) txlineMicrostrip('Width', w50, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er, ...
                             'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
sp1  = sparameters(line(1e-3), f0);
beta = -angle(rfparam(sp1, 2, 1)) / 1e-3;
dL   = deg2rad(bits) / beta;
sw   = switch_sparams(f, sw_il_db, sw_rl_db);
states = [0 0; 1 0; 0 1; 1 1];

%% Line S-parameters, computed once per length
uniq  = unique(round([L_ref_list, L_ref_list + dL(1), L_ref_list + dL(2), L_mid_list] * 1e6));
cache = containers.Map('KeyType', 'double', 'ValueType', 'any');
for u = uniq
    cache(u) = sparameters(line(u * 1e-6), f);
end
ln = @(L) cache(round(L * 1e6));

%% Sweep
nR = numel(L_ref_list);  nM = numel(L_mid_list);
worst_rl = zeros(nR, nM);  worst_err = zeros(nR, nM);  spread = zeros(nR, nM);
for i = 1:nR
    for j = 1:nM
        [rl, err, il] = score(L_ref_list(i), L_mid_list(j), dL, states, sw, ln, f, f0, inb, sw_iso_db);
        worst_rl(i, j) = max(rl);  worst_err(i, j) = max(abs(err));  spread(i, j) = max(il) - min(il);
    end
end

[RR, MM] = ndgrid(L_ref_list * 1e3, L_mid_list * 1e3);
T = table(RR(:), MM(:), worst_rl(:), worst_err(:), spread(:), 'VariableNames', ...
    {'L_ref_mm', 'L_mid_mm', 'worst_s11_db', 'worst_phase_error_deg', 'loss_spread_db'});
writetable(T, fullfile(repo, 'experiments', 'phase-shifter-matching.csv'));

% Best: meet the return loss target with 2 dB of margin, then the shortest
% total length, since every extra mm is loss (requirements R7). Phase error
% does not separate the layouts: equal extra length on both paths keeps it.
ok = T.worst_s11_db <= -12;
if ~any(ok), ok = T.worst_s11_db <= min(T.worst_s11_db) + 1; end
C = T(ok, :);
C.total_mm = C.L_ref_mm * 2 + C.L_mid_mm;
C = sortrows(C, {'total_mm', 'worst_s11_db'});
best = C(1, :);

% The layout the first sim used: 5 mm reference, stages back to back (3 mm)
[rl0, ~, ~] = score(5e-3, 3e-3, dL, states, sw, ln, f, f0, inb, sw_iso_db);

fprintf('--- Return loss fix, worst case over 4 states and 5.725-5.875 GHz ---\n');
fprintf('original layout (ref 5 mm, joint 3 mm):  worst S11 %.1f dB\n', max(rl0));
fprintf('chosen layout   (ref %.1f mm, joint %.1f mm): worst S11 %.1f dB, phase error %.1f deg, loss spread %.2f dB\n', ...
        best.L_ref_mm, best.L_mid_mm, best.worst_s11_db, best.worst_phase_error_deg, best.loss_spread_db);
fprintf('%d of %d layouts meet -12 dB\n', nnz(T.worst_s11_db <= -12), height(T));

%% The four states with the chosen lengths, same columns as phase-shifter-states.csv
[rl, err, il, ph] = score(best.L_ref_mm * 1e-3, best.L_mid_mm * 1e-3, dL, states, sw, ln, f, f0, inb, sw_iso_db);
S = table((0:3).', (states * bits.'), ph, err, il, rl, 'VariableNames', ...
    {'state', 'target_deg', 'phase_deg', 'error_deg', 'insertion_loss_db', 'worst_s11_in_band_db'});
S.L_ref_mm(:) = best.L_ref_mm;  S.L_mid_mm(:) = best.L_mid_mm;
S.line_90_mm(:) = best.L_ref_mm + dL(1) * 1e3;  S.line_180_mm(:) = best.L_ref_mm + dL(2) * 1e3;
writetable(S, fullfile(repo, 'experiments', 'phase-shifter-states-matched.csv'));
disp(S(:, 1:6));

%% Plot
fig = figure('Color', 'w', 'Position', [100 100 760 520]);
theme(fig, 'light');
imagesc(L_mid_list * 1e3, L_ref_list * 1e3, worst_rl, [-25 -5]); axis xy; colorbar;
hold on;
contour(L_mid_list * 1e3, L_ref_list * 1e3, worst_rl, [-10 -10], 'w', 'LineWidth', 1.5);
plot(3, 5, 'wx', 'MarkerSize', 12, 'LineWidth', 2);
plot(best.L_mid_mm, best.L_ref_mm, 'wo', 'MarkerSize', 12, 'LineWidth', 2);
xlabel('trace between the two stages (mm)'); ylabel('reference path length (mm)');
title('Worst return loss over the four states (dB). x: first layout, o: chosen');
exportgraphics(fig, fullfile(repo, 'results', 'phase_shifter_matching.png'), 'Resolution', 200);

%% ------------------------------------------------------------------------
function [rl, err, il, ph] = score(L_ref, L_mid, dL, states, sw, ln, f, f0, inb, iso_db)
[~, i0] = min(abs(f - f0));
leak = 10^(-2*iso_db/20);
mid  = ln(L_mid);
rl = zeros(4, 1);  err = zeros(4, 1);  il = zeros(4, 1);  ph = zeros(4, 1);
s21ref = [];
for s = 1:4
    st = cell(1, 2);
    for k = 1:2
        on  = cascadesparams(sw, ln(L_ref + states(s, k) * dL(k)), sw);
        off = ln(L_ref + (1 - states(s, k)) * dL(k));
        P = on.Parameters;
        P(2,1,:) = P(2,1,:) + leak * off.Parameters(2,1,:);
        P(1,2,:) = P(2,1,:);
        st{k} = sparameters(P, f);
    end
    sp  = cascadesparams(st{1}, mid, st{2});
    s21 = squeeze(rfparam(sp, 2, 1));
    s11 = squeeze(rfparam(sp, 1, 1));
    s22 = squeeze(rfparam(sp, 2, 2));
    if s == 1, s21ref = s21; end
    rel   = mod(rad2deg(-angle(s21(i0) / s21ref(i0))) + 1e-9, 360);
    if rel > 315, rel = rel - 360; end
    ph(s)  = rel;
    err(s) = rel - states(s, :) * [90; 180];
    il(s)  = -20*log10(abs(s21(i0)));
    rl(s)  = 20*log10(max(abs([s11(inb); s22(inb)])));
end
end

function sp = switch_sparams(f, il_db, rl_db)
n = numel(f);
a = 10^(-il_db/20);  g = 10^(-rl_db/20);
S = zeros(2, 2, n);
S(1,1,:) = g;  S(2,2,:) = g;  S(2,1,:) = a;  S(1,2,:) = a;
sp = sparameters(S, f);
end
