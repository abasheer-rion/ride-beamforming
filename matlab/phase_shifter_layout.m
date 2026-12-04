%% The phase shifter as drawn on board B, and a fix
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% phase_shifter_matching.m picked the line lengths (3 mm reference, 5 mm
% joint, 9.90 / 16.80 mm delay lines) with each line touching the switch
% directly. On the board (receive-board.kicad_pcb, channel 1) the 1 x 1 mm
% switch has 0.15 mm pads, so every line reaches it through a 0.2 mm trace,
% and every line has a 100 pF 0402 DC block on a 0.5 mm stub:
%
%   J101 -0.5mm 2.78- C101 -0.2mm 1.00- U101 =stage 90= U102 -0.2mm 1.00- C104
%        -0.5mm 0.58- TL103 5.00 -0.2mm 1.30- U103 =stage 180= U104
%        -0.2mm 2.00- C107 -0.5mm 0.58- TL106 12.00 -> combiner
%
%   each path of a stage:  switch -0.2mm La- C -0.5mm 0.58- TL (3.26 mm wide)
%                          -0.2mm Lb- switch
%        90 deg stage:  La 3.82, Lb 4.12;  180 deg stage: La 4.60, Lb 4.90
%
% On 1.6 mm FR 4 a 0.2 mm trace is about 146 ohm, and 4 mm of it is about 50
% deg at 5.8 GHz, so these are not "just connections". A 100 pF 0402 is far
% above its self resonance at 5.8 GHz and acts as its ~0.4 nH lead
% inductance (about +14 ohm in series).
%
% This script compares, for the whole channel (SMA to combiner input):
%   A. the matched sim: lines touch the switches, ideal DC blocks
%   B. the board as drawn
%   C. 0.5 mm fans, DC blocks picked to resonate at 5.8 GHz, and the
%      reference and joint lengths re-swept with the fans included
%   D. 0.3 mm fans (the 50 ohm line runs up to the pad), DC blocks only at
%      the channel input and output, lengths re-swept
%
% Switch model as in phase_shifter_2bit.m: 0.65 dB loss, 15 dB return loss,
% 22 dB isolation, but with the reflection at 90 deg so the switch is
% passive (see switch_sparams; the real-valued version has gain). Not modelled: the steps between widths, the switch pad,
% the open stub left by the off path, radiation. Those need the EM model.
%
% Output:  experiments/phase-shifter-layout.csv
%          experiments/phase-shifter-states-layout.csv  (fix D, for the DOA sims)
%          results/phase_shifter_layout.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Board, switch and capacitor (FR 4, as in requirements.md R18)
er = 4.4;  tand = 0.02;  h = 1.6e-3;  t_cu = 35e-6;  sigma_cu = 5.8e7;
sw_il_db = 0.65;  sw_rl_db = 15;  sw_iso_db = 22;
esl  = 0.4e-9;              % 0402 lead inductance (typical 0.3-0.5 nH; check the vendor model)
esr  = 0.15;                % 0402 series resistance at GHz (ohm, typical)
bits = [90 180];
f0   = prm.f;
band = [5.725e9 5.875e9];
f    = linspace(5.5e9, 6.1e9, 61);
inb  = f >= band(1) & f <= band(2);
[~, i0] = min(abs(f - f0));
states = [0 0; 1 0; 0 1; 1 1];

w50 = fzero(@(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er), f0) - 50, ...
            [0.2*h 5*h]);
ms  = @(w, L) cached_line(w, L, h, t_cu, er, tand, sigma_cu, f);
sp1 = sparameters(txlineMicrostrip('Width', w50, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er, ...
               'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', 1e-3), f0);
beta = -angle(rfparam(sp1, 2, 1)) / 1e-3;
dL   = deg2rad(bits) / beta;                      % 6.90 and 13.80 mm

for w = [0.2 0.5 w50*1e3]
    tl = txlineMicrostrip('Width', w*1e-3, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er);
    fprintf('%.2f mm trace on 1.6 mm FR 4: Z0 = %.0f ohm\n', w, getZ0(tl, f0));
end
C_res = 1 / ((2*pi*f0)^2 * esl);
fprintf('100 pF 0402 at 5.8 GHz: %+.1f ohm.  Series resonant value for %.1f nH: %.2f pF\n', ...
        2*pi*f0*esl - 1/(2*pi*f0*100e-12), esl*1e9, C_res*1e12);

sw   = switch_sparams(f, sw_il_db, sw_rl_db);
capf = @(C) series_z(f, esr + 1j*(2*pi*f*esl - 1./(2*pi*f*C)));
thru = sparameters(repmat([0 1; 1 0], 1, 1, numel(f)), f);

%% The three layouts
% fan(k, end): 0.2 mm trace from the switch, stage k, end 1 (to the cap) or 2
L.A = struct('fan', zeros(2, 2), 'inner', true, 'stub', 0, 'cap', 'ideal', 'in', [0 0], 'mid', [0 0], 'out', 0, ...
             'Lref', 3e-3, 'Lmid', 5e-3);
L.B = struct('fan', [3.82 4.12; 4.60 4.90]*1e-3, 'inner', true, 'stub', 0.58e-3, 'cap', 100e-12, ...
             'in', [2.78 1.00]*1e-3, 'mid', [1.00 1.30]*1e-3, 'out', 2.00e-3, 'Lref', 3e-3, 'Lmid', 5e-3);
L.C = struct('fan', 0.5e-3*ones(2, 2), 'inner', true, 'stub', 0.3e-3, 'cap', C_res, ...
             'in', [1.00 0.50]*1e-3, 'mid', [0.50 0.50]*1e-3, 'out', 0.50e-3, 'Lref', 3e-3, 'Lmid', 5e-3);
% D: the 50 ohm line runs up to the pad (0.3 mm of narrow trace), and DC
% blocks only at the channel input and output. Between switches every RF
% port sits at the same DC level, so the 5 inner blocks may not be needed:
% check the SKY13587 data sheet before relying on it.
L.D = struct('fan', 0.3e-3*ones(2, 2), 'inner', false, 'stub', 0, 'cap', C_res, ...
             'in', [1.00 0.30]*1e-3, 'mid', [0.30 0.30]*1e-3, 'out', 0.30e-3, 'Lref', 3e-3, 'Lmid', 5e-3);

parts = struct('ms', ms, 'w50', w50, 'sw', sw, 'capf', capf, 'thru', thru, 'dL', dL, 'iso', sw_iso_db, 'f', f);

% Fixes C and D: re-sweep the free lengths with the fans in (as phase_shifter_matching.m did)
Lref_list = (3:0.5:12) * 1e-3;  Lmid_list = (3:0.5:16) * 1e-3;
[AA, BB] = ndgrid(Lref_list, Lmid_list);
for fx = {'C', 'D'}
    worst = zeros(size(AA));
    for q = 1:numel(AA)
        lay = L.(fx{1});  lay.Lref = AA(q);  lay.Lmid = BB(q);
        r = channel_states(lay, parts, states, i0, inb);
        worst(q) = max(r.rl);
    end
    ok = worst <= -12;                                 % 10 dB target with 2 dB margin
    if any(ok(:))
        tot = 2*AA + BB;  tot(~ok) = inf;  [~, q] = min(tot(:));   % shortest = least loss
    else
        [~, q] = min(worst(:));
    end
    L.(fx{1}).Lref = AA(q);  L.(fx{1}).Lmid = BB(q);
    fprintf('Fix %s: reference %.1f mm, joint %.1f mm, worst S11 %.1f dB (%d of %d layouts reach -12 dB)\n', ...
            fx{1}, AA(q)*1e3, BB(q)*1e3, worst(q), nnz(ok), numel(ok));
end

%% Results
names = {'A matched sim (no fans)', 'B board as drawn', 'C 0.5 mm fans, tuned caps', 'D 0.3 mm fans, 2 caps'};
keys  = {'A', 'B', 'C', 'D'};
rows = {};  res = struct();
fprintf('\n%-26s %s\n', '', 'state:      0        90       180       270');
for k = 1:4
    r = channel_states(L.(keys{k}), parts, states, i0, inb);
    res.(keys{k}) = r;
    fprintf('%-26s phase   %s\n', names{k}, sprintf('%9.1f', r.ph));
    fprintf('%-26s loss dB %s   spread %.2f dB\n', '', sprintf('%9.2f', r.il), max(r.il) - min(r.il));
    fprintf('%-26s S11 dB  %s   (worst in band)\n', '', sprintf('%9.1f', r.rl));
    for s = 1:4
        rows(end+1, :) = {keys{k}, names{k}, s-1, 90*(s-1), r.ph(s), r.ph(s) - 90*(s-1), r.il(s), r.rl(s)}; %#ok<SAGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'layout', 'description', 'state', 'target_deg', 'phase_deg', ...
    'error_deg', 'insertion_loss_db', 'worst_s11_in_band_db'});
writetable(T, fullfile(repo, 'experiments', 'phase-shifter-layout.csv'));

% Fix D in the same columns as phase-shifter-states.csv, so the DOA sims can read it
r = res.D;
S = table((0:3).', [0 90 180 270].', r.ph, r.ph - [0 90 180 270].', r.il, r.rl, ...
    'VariableNames', {'state', 'target_deg', 'phase_deg', 'error_deg', 'insertion_loss_db', 's11_db'});
writetable(S, fullfile(repo, 'experiments', 'phase-shifter-states-layout.csv'));

%% Plot: phase error, loss and return loss of the four states, A / B / C
fig = figure('Color', 'w', 'Position', [100 100 1150 380]);
theme(fig, 'light');
tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact');
lab = categorical({'0', '90', '180', '270'});  lab = reordercats(lab, {'0', '90', '180', '270'});
ax = nexttile(tl);
bar(ax, lab, [res.A.ph - [0 90 180 270].', res.B.ph - [0 90 180 270].', res.C.ph - [0 90 180 270].', res.D.ph - [0 90 180 270].']);
yline(ax, [-10 10], 'k:'); grid(ax, 'on'); ylabel(ax, 'phase error (deg)'); xlabel(ax, 'state (deg)');
title(ax, 'Phase error (limit 10 deg, R3)');
ax = nexttile(tl);
bar(ax, lab, [res.A.il, res.B.il, res.C.il, res.D.il]); grid(ax, 'on');
ylabel(ax, 'loss at 5.8 GHz (dB)'); xlabel(ax, 'state (deg)'); title(ax, 'Insertion loss (spread limit 1 dB, R5)');
ax = nexttile(tl);
bar(ax, lab, [res.A.rl, res.B.rl, res.C.rl, res.D.rl]); yline(ax, -10, 'k:'); grid(ax, 'on');
ylabel(ax, 'worst S11 in band (dB)'); xlabel(ax, 'state (deg)'); title(ax, 'Return loss (limit -10 dB, R6)');
legend(ax, names, 'Location', 'southoutside');
title(tl, 'One channel, SMA to combiner, FR 4 1.6 mm: matched sim vs board as drawn vs two fixes');
exportgraphics(fig, fullfile(repo, 'results', 'phase_shifter_layout.png'), 'Resolution', 200);
fprintf('Saved experiments/phase-shifter-layout.csv, phase-shifter-states-layout.csv, results/phase_shifter_layout.png\n');

%% ------------------------------------------------------------------------
function r = channel_states(lay, p, states, i0, inb)
% S-parameters of the whole channel for each of the four states.
seg = @(w, Lx) pick(Lx > 0, @() p.ms(w, Lx), p.thru);
if ischar(lay.cap), cap = p.thru; else, cap = p.capf(lay.cap); end
if lay.inner, icap = cap; else, icap = p.thru; end
w50 = p.w50;  n02 = 0.2e-3;  n05 = 0.5e-3;
% one path of stage k with line length Lline
path = @(k, Lline) cascadesparams(seg(n02, lay.fan(k, 1)), icap, seg(n05, lay.stub), ...
                                  p.ms(w50, Lline), seg(n02, lay.fan(k, 2)));
pin  = cascadesparams(seg(n05, lay.in(1)), cap, seg(n02, lay.in(2)));
pmid = cascadesparams(seg(n02, lay.mid(1)), icap, seg(n05, lay.stub), p.ms(w50, lay.Lmid), seg(n02, lay.mid(2)));
pout = cascadesparams(seg(n02, lay.out), cap, seg(n05, lay.stub), p.ms(w50, 12e-3));
leak = 10^(-2*p.iso/20);
r = struct('ph', zeros(4, 1), 'il', zeros(4, 1), 'rl', zeros(4, 1));
ref = [];
for s = 1:4
    st = cell(1, 2);
    for k = 1:2
        on  = cascadesparams(p.sw, path(k, lay.Lref + states(s, k)*p.dL(k)), p.sw);
        off = path(k, lay.Lref + (1 - states(s, k))*p.dL(k));
        P = on.Parameters;
        P(2,1,:) = P(2,1,:) + leak * off.Parameters(2,1,:);
        P(1,2,:) = P(2,1,:);
        st{k} = sparameters(P, p.f);
    end
    sp  = cascadesparams(pin, st{1}, pmid, st{2}, pout);
    assert(all(arrayfun(@(q) norm(sp.Parameters(:, :, q)), 1:numel(p.f)) <= 1 + 1e-9), ...
           'channel_states: result is not passive');
    s21 = squeeze(rfparam(sp, 2, 1));  s11 = squeeze(rfparam(sp, 1, 1));  s22 = squeeze(rfparam(sp, 2, 2));
    if s == 1, ref = s21; end
    rel = mod(rad2deg(-angle(s21(i0) / ref(i0))) + 1e-9, 360);
    if rel > 315, rel = rel - 360; end
    r.ph(s) = rel;
    r.il(s) = -20*log10(abs(s21(i0)));
    r.rl(s) = 20*log10(max(abs([s11(inb); s22(inb)])));
end
end

function sp = cached_line(w, L, h, t, er, tand, sigma, f)
% Microstrip S-parameters, computed once per (width, length).
persistent cache
if isempty(cache), cache = containers.Map('KeyType', 'char', 'ValueType', 'any'); end
key = sprintf('%.4f_%.4f', w*1e3, L*1e3);
if ~isKey(cache, key)
    cache(key) = sparameters(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er, ...
                 'LossTangent', tand, 'SigmaCond', sigma, 'LineLength', L), f);
end
sp = cache(key);
end

function out = pick(c, a, b)
if c, out = a(); else, out = b; end
end

function sp = series_z(f, Z)
Z0 = 50;  n = numel(f);  S = zeros(2, 2, n);
S(1,1,:) = Z ./ (Z + 2*Z0);  S(2,2,:) = S(1,1,:);
S(2,1,:) = 2*Z0 ./ (Z + 2*Z0);  S(1,2,:) = S(2,1,:);
sp = sparameters(S, f);
end

function sp = switch_sparams(f, il_db, rl_db)
% Reflection at 90 deg to the through path. With both real (as in
% phase_shifter_2bit.m) the matrix [g a; a g] has a singular value a + g =
% 1.11 at 0.65 dB / 15 dB: a switch with gain, which makes resonances look
% far worse than they are. [jg a; a jg] has |jg +- a| = sqrt(a^2 + g^2) < 1.
n = numel(f);
a = 10^(-il_db/20);  g = 10^(-rl_db/20);
S = zeros(2, 2, n);
S(1,1,:) = 1j*g;  S(2,2,:) = 1j*g;  S(2,1,:) = a;  S(1,2,:) = a;
sp = sparameters(S, f);
end
