%% The 2 bit phase shifter as laid out on board B
%
% phase_shifter_matching.m picked a 3 mm reference path and a 5 mm joint with the
% switches joined straight onto the 50 ohm lines. On the board the 1x1 mm switch
% pins cannot take a 3.26 mm line, so every line starts and ends in a narrow fan
% from the switch pin out to the DC block cap or the line. The fans are equal on
% both lines of a stage. The delay lines are bent into arches (same centre line
% length). Here we model one channel as laid out, from the input DC block to the
% end of its 12 mm feed line, and compare ways of drawing the fans:
%
%   A  as laid out: 0.2 mm wide all the way (3.82 mm in the 90 stage, 4.60 mm in the 180 stage)
%   B  linear taper from 0.2 mm at the pin to 3.26 mm at the cap or line
%   C  0.2 mm for the first 0.4 mm (clear of the next pin), then 1.0 mm wide
%   D  exponential taper in impedance, 0.2 mm to 3.26 mm
%
% For the best option we sweep the reference and joint lengths again with the
% fans in, because the fans move the match. Arch bends and the cap pads are not
% modelled as discontinuities; the EM check later will read somewhat worse.
%
% Output:  experiments/phase-shifter-as-laid-out.csv
%          results/phase_shifter_as_laid_out.png

clear; close all;
here = fileparts(mfilename('fullpath'));
repo = fileparts(here);
er = 4.4;  tand = 0.02;  h = 1.6e-3;  t_cu = 35e-6;  sigma_cu = 5.8e7;
sw_il_db = 0.65;  sw_rl_db = 15;  sw_iso_db = 22;          % as in phase_shifter_matching.m
f0 = 5.8e9;  band = [5.725e9 5.875e9];
f  = linspace(5.6e9, 6.0e9, 41);  inb = f >= band(1) & f <= band(2);  [~, i0] = min(abs(f - f0));
w50 = 3.26e-3;  C_dc = 100e-12;  L_esl = 0.4e-9;           % 0402 100 pF, about 0.4 nH
d90 = 6.901e-3;  d180 = 13.802e-3;                         % extra length of the delay lines
L_feed = 12e-3;  io_fan = 1.0e-3;  out_fan = 2.0e-3;
states = [0 0; 1 0; 0 1; 1 1];  targets = states * [90; 180];

global CACHE %#ok<GVMIS>
CACHE = containers.Map();
sw  = sparameters(sw_S(f, sw_il_db, sw_rl_db), f);
cap = sparameters(abcd2s(series_abcd(1 ./ (1j*2*pi*f*C_dc) + 1j*2*pi*f*L_esl)), f);

% Fan length as laid out (gen_pcb.py): the reference fans reach 2.6 mm out and far
% enough along that the arch span is taken up; the delay fans are made the same length.
span = struct('d90', 7.2e-3, 'd180', 9.2e-3);              % arch end to end (gen_footprints.py)
fanlen = @(L_ref, s) hypot(0.7e-3 + (s - L_ref) / 2, 2.6e-3);

opts = {'B as laid out, 0.2 mm', 'C linear taper 0.2 to 3.26 mm', ...
        'D 0.2 mm for 0.4 mm then 1.0 mm', 'E exponential taper 0.2 to 3.26 mm', ...
        'F 0.6 mm linear taper at every pin, lines bend instead of fans'};
rows = {};
cap0 = sparameters(abcd2s(series_abcd(1 ./ (1j*2*pi*f*C_dc))), f);   % ideal cap, for the check row
[ph, err, il, rl] = channel(0, 3e-3, 5e-3);
fprintf('%-38s err %5.1f deg  loss %.2f to %.2f dB  spread %.2f dB  worst S11 %.1f dB\n', ...
        'schematic model (no fans, ideal caps)', max(abs(err)), min(il), max(il), max(il) - min(il), max(rl));
for s = 1:4
    rows(end+1, :) = {'schematic model, no fans, ideal caps', 3, 5, s - 1, targets(s), ph(s), err(s), il(s), ...
                      max(il) - min(il), max(rl)}; %#ok<SAGROW>
end
for o = 1:numel(opts)
    [ph, err, il, rl] = channel(o, 3e-3, 5e-3);
    for s = 1:4
        rows(end+1, :) = {opts{o}, 3, 5, s - 1, targets(s), ph(s), err(s), il(s), max(il) - min(il), max(rl)}; %#ok<SAGROW>
    end
    fprintf('%-38s err %5.1f deg  loss %.2f to %.2f dB  spread %.2f dB  worst S11 %.1f dB\n', ...
            opts{o}, max(abs(err)), min(il), max(il), max(il) - min(il), max(rl));
end

% A 100 pF 0402 is far above its own resonance at 5.8 GHz (about 0.8 GHz with 0.4 nH),
% so each DC block is a 14.6 ohm inductor. A 1.8 pF part resonates near 5.8 GHz and
% blocks DC just as well. Try the tapers again with 1.8 pF DC blocks.
C_dc = 1.8e-12;
cap = sparameters(abcd2s(series_abcd(1 ./ (1j*2*pi*f*C_dc) + 1j*2*pi*f*L_esl)), f);
best_o = 0;  best = inf;
for o = [2 5]
    [ph, err, il, rl] = channel(o, 3e-3, 5e-3);
    name = [opts{o} ', 1.8 pF'];
    for s = 1:4
        rows(end+1, :) = {name, 3, 5, s - 1, targets(s), ph(s), err(s), il(s), max(il) - min(il), max(rl)}; %#ok<SAGROW>
    end
    fprintf('%-38s err %5.1f deg  loss %.2f to %.2f dB  spread %.2f dB  worst S11 %.1f dB\n', ...
            name, max(abs(err)), min(il), max(il), max(il) - min(il), max(rl));
    score = max(il) + 5 * (max(rl) > -10);
    if score < best, best = score; best_o = o; end
end
opts{best_o} = [opts{best_o} ', 1.8 pF'];
grid = [];
for L_ref = (3:0.5:12) * 1e-3
    for L_mid = (3:0.5:16) * 1e-3
        [~, err, il, rl] = channel(best_o, L_ref, L_mid);
        grid(end+1, :) = [L_ref * 1e3, L_mid * 1e3, max(abs(err)), max(il), max(il) - min(il), max(rl)]; %#ok<SAGROW>
    end
end
ok = grid(:, 6) <= -10 & grid(:, 3) <= 10 & grid(:, 5) <= 1;
if any(ok)
    g = grid(ok, :);  [~, k] = min(g(:, 4));  pick = g(k, :);
else
    [~, k] = min(grid(:, 6));  pick = grid(k, :);
end
[ph, err, il, rl] = channel(best_o, pick(1) * 1e-3, pick(2) * 1e-3);
for s = 1:4
    rows(end+1, :) = {[opts{best_o} ', re-tuned'], pick(1), pick(2), s - 1, targets(s), ph(s), err(s), il(s), ...
                      max(il) - min(il), max(rl)}; %#ok<SAGROW>
end
fprintf('re-tuned %s: ref %.0f mm, joint %.0f mm: err %.1f deg, loss %.2f to %.2f dB, spread %.2f dB, worst S11 %.1f dB\n', ...
        opts{best_o}, pick(1), pick(2), max(abs(err)), min(il), max(il), max(il) - min(il), max(rl));

T = cell2table(rows, 'VariableNames', {'option', 'L_ref_mm', 'L_mid_mm', 'state', 'target_deg', 'phase_deg', ...
    'error_deg', 'insertion_loss_db', 'loss_spread_db', 'worst_s11_in_band_db'});
writetable(T, fullfile(repo, 'experiments', 'phase-shifter-as-laid-out.csv'));

fig = figure('Color', 'w', 'Position', [100 100 760 420]);
theme(fig, 'light');
names = unique(T.option, 'stable');
loss = reshape(T.insertion_loss_db, 4, []).';
s11  = reshape(T.worst_s11_in_band_db, 4, []).';
tiledlayout(1, 2);
nexttile; bar(loss); ylabel('loss per state (dB)'); xticklabels(char(65:64+numel(names)).'); grid on;
legend('0', '90', '180', '270', 'Location', 'northwest'); title('Loss, input cap to end of feed');
nexttile; bar(s11(:, 1)); hold on; yline(-10, 'r--'); ylabel('worst S11 in band (dB)');
xticklabels(char(65:64+numel(names)).'); grid on; title('Match; last bar is the re-tuned pick');
exportgraphics(fig, fullfile(repo, 'results', 'phase_shifter_as_laid_out.png'), 'Resolution', 200);

% ---------------------------------------------------------------- one channel
function [ph, err, il, rl] = channel(o, L_ref, L_mid)
f = evalin('base', 'f');  i0 = evalin('base', 'i0');  inb = evalin('base', 'inb');
sw = evalin('base', 'sw');  cap = evalin('base', 'cap');
if o == 0, cap = evalin('base', 'cap0'); end
states = evalin('base', 'states');
fanlen = evalin('base', 'fanlen');  span = evalin('base', 'span');
iso = evalin('base', 'sw_iso_db');  leak = 10^(-2*iso/20);
dl = [evalin('base', 'd90'), evalin('base', 'd180')];
sp = {span.d90, span.d180};
F = [fanlen(L_ref, sp{1}), fanlen(L_ref, sp{2})];
io = evalin('base', 'io_fan');  of = evalin('base', 'out_fan');
if o == 5, F = [0.6e-3 0.6e-3];  io = 0.6e-3;  of = 0.6e-3; end
ph = zeros(4, 1); err = ph; il = ph; rl = ph;  ref = [];
for s = 1:4
    st = cell(1, 2);
    for k = 1:2
        path = @(L) cascadesparams(fan(o, F(k), false), cap, ln(3.26e-3, L), fan(o, F(k), true));
        on  = cascadesparams(sw, path(L_ref + states(s, k) * dl(k)), sw);
        off = path(L_ref + (1 - states(s, k)) * dl(k));
        P = on.Parameters;
        P(2,1,:) = P(2,1,:) + leak * off.Parameters(2,1,:);
        P(1,2,:) = P(2,1,:);
        st{k} = sparameters(P, f);
    end
    joint = cascadesparams(fan(o, io, false), cap, ln(3.26e-3, L_mid), fan(o, io, true));
    total = cascadesparams(cap, fan(o, io, true), st{1}, joint, st{2}, fan(o, of, false), cap, ...
                           ln(3.26e-3, evalin('base', 'L_feed')));
    s21 = squeeze(rfparam(total, 2, 1));
    if s == 1, ref = s21(i0); end
    rel = mod(rad2deg(-angle(s21(i0) / ref)) + 1e-9, 360);
    if rel > 315, rel = rel - 360; end
    ph(s) = rel;  err(s) = rel - states(s, :) * [90; 180];
    il(s) = -20*log10(abs(s21(i0)));
    rl(s) = 20*log10(max(abs([squeeze(rfparam(total, 1, 1)); squeeze(rfparam(total, 2, 2))]) .* [inb.'; inb.']));
end
end

function sp = fan(o, L, rev)
% fan from the switch pin (narrow end first) out to the cap or line; rev flips it
n = 12;  x = ((1:n) - 0.5) / n;
if o == 0, sp = ln(3.26e-3, 1e-6); return; end
switch o
    case 1, w = 0.2e-3 * ones(1, n);
    case {2, 5}, w = 0.2e-3 + (3.26e-3 - 0.2e-3) * x;
    case 3, w = 1.0e-3 * ones(1, n);  w(x * L < 0.4e-3) = 0.2e-3;
    case 4
        z1 = zof(0.2e-3);  z2 = 50;
        w = arrayfun(@(z) wof(z), z1 * (z2 / z1) .^ x);
end
if rev, w = fliplr(w); end
sp = ln(w(1), L / n);
for k = 2:n
    sp = cascadesparams(sp, ln(w(k), L / n));
end
end

function sp = ln(w, L)
global CACHE %#ok<GVMIS>
key = sprintf('%.5f_%.6f', w * 1e3, L * 1e3);
if ~isKey(CACHE, key)
    t = txlineMicrostrip('Width', w, 'Height', 1.6e-3, 'Thickness', 35e-6, 'EpsilonR', 4.4, ...
                         'LossTangent', 0.02, 'SigmaCond', 5.8e7, 'LineLength', L);
    CACHE(key) = sparameters(t, evalin('base', 'f'));
end
sp = CACHE(key);
end

function z = zof(w)
z = getZ0(txlineMicrostrip('Width', w, 'Height', 1.6e-3, 'Thickness', 35e-6, 'EpsilonR', 4.4), 5.8e9);
end

function w = wof(z)
w = fzero(@(x) zof(x) - z, [0.1e-3 6e-3]);
end

function S = sw_S(f, il_db, rl_db)
a = 10^(-il_db/20);  g = 10^(-rl_db/20);
S = zeros(2, 2, numel(f));
% S11 in quadrature with S21: same magnitudes as phase_shifter_matching.m, but a passive
% matrix (real S11 = S21 has an eigenvalue above 1, which blows up next to a big mismatch)
S(1,1,:) = 1j*g;  S(2,2,:) = 1j*g;  S(2,1,:) = a;  S(1,2,:) = a;
end

function A = series_abcd(Z)
A = zeros(2, 2, numel(Z));
A(1,1,:) = 1;  A(2,2,:) = 1;  A(1,2,:) = Z;
end
