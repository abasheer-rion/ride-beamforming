%% build_options.m
% Compares three ways to build the receive board now that the lab can only
% make single layer boards.
%
%   M4  JLCPCB 4 layer JLC04161H-7628, microstrip on L1 over ground on L2
%       (7628 prepreg 0.2104 mm, er 4.4; core 1.065 mm, er 4.6, jlcpcb.com/impedance)
%   M2  JLCPCB 2 layer 0.8 mm FR 4, microstrip (er 4.6 as JLCPCB lists for FR 4)
%   S   single layer, lab milled: coplanar waveguide (CPW) on 1.6 mm FR 4,
%       er 4.4, nothing under it. Smallest gap 0.2 mm (our guess for the lab mill).
%
% For each option: line table, the phase shifter with switch pin tapers,
% 1.8 pF DC blocks and their pads (re-tuned reference and joint lengths), the
% three Wilkinson combiner with the resistor where it can really sit, a 3
% resonator 10 percent filter, range with one PMA3-83LN+, and cost.
%
% Circuit models only (RF Toolbox). Everything is cascaded as ABCD arrays so
% the length search is fast. Writes experiments/build-options-*.csv and
% results/build_options.png.

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

global CACHE %#ok<GVMIS>
CACHE = containers.Map();

f0 = 5.8e9;  band = [5.725e9 5.875e9];
f  = linspace(5.6e9, 6.0e9, 41);  inb = f >= band(1) & f <= band(2);
[~, i0] = min(abs(f - f0));
c0 = 299792458;  lam0 = c0 / f0;

% DC block: Murata GJM1555C1H1R8BB01 (GJM15, 0402, C0G, 1.8 pF +-0.1 pF).
% ESL about 0.4 nH and ESR about 0.3 ohm (our model), which puts its self
% resonance near 1/(2 pi sqrt(L C)) = 5.9 GHz, right on our band.
C_dc = 1.8e-12;  L_esl = 0.4e-9;  R_esr = 0.3;
f_srf = 1 / (2*pi*sqrt(L_esl * C_dc));
% SKY13587 as in phase_shifter_matching.m
sw_il_db = 0.65;  sw_rl_db = 15;  sw_iso_db = 22;
w_pin = 0.2e-3;  pin_pitch = 0.35e-3;  L_feed = 12e-3;

% name, type, h, er, copper, minimum clearance, fab estimate (5 boards, 132 x 142 mm)
opt = struct( ...
  'key',  {'M4', 'M2', 'S'}, ...
  'name', {'M 4 layer JLC04161H-7628', 'M 2 layer 0.8 mm', 'S single layer CPW, lab'}, ...
  'type', {'ms', 'ms', 'cpw'}, ...
  'h',    {0.2104e-3, 0.8e-3, 1.6e-3}, ...
  'er',   {4.4, 4.6, 4.4}, ...
  't',    {21e-6, 35e-6, 18e-6}, ...   % toolbox caps t/h (M4) and t/gap (S) at 0.1, so thinner copper stands in for 35 um
  'clr',  {0.15e-3, 0.15e-3, 0.2e-3}, ...
  'fab',  {60, 25, 0});          % board + shipping + duty, estimates (see findings note)
% M4 filter: on the main board L2 is cut away under the filter so it sees L3,
% 0.2104 + 0.0152 + 1.065 mm of mixed 4.4 / 4.6 dielectric.
h_m4_filter = 0.2104e-3 + 0.0152e-3 + 1.065e-3;  er_m4_filter = (0.2104*4.4 + 1.08*4.6) / 1.29;
tand = 0.02;
parts_usd = 82;   % R22, parts with tax and shipping

%% 1. Line table
lines = {};
for k = 1:3
    o = opt(k);
    if strcmp(o.type, 'ms')
        g50 = 0;  w50 = fzero(@(w) z0of(o, w, 0) - 50, [0.06 15] * o.h);
        g70 = 0;  w70 = fzero(@(w) z0of(o, w, 0) - 70.7, [0.06 15] * o.h);
    else
        g50 = 0.2e-3;  w50 = fzero(@(w) z0of(o, w, g50) - 50, [0.2e-3 6e-3]);
        g70 = 0.2e-3;  w70 = 0.25e-3;
        if z0of(o, w70, g70) < 70.7   % a 0.25 mm strip is as thin as we let the mill go: widen the gap
            g70 = fzero(@(g) z0of(o, w70, g) - 70.7, [0.2e-3 3e-3]);
        else
            w70 = fzero(@(w) z0of(o, w, g70) - 70.7, [0.25e-3 6e-3]);
        end
    end
    [ee50, a50] = eeff_of(o, w50, g50, f0);  ee70 = eeff_of(o, w70, g70, f0);
    lg50 = lam0 / sqrt(ee50);  lg70 = lam0 / sqrt(ee70);
    opt(k).w50 = w50;  opt(k).g50 = g50;  opt(k).w70 = w70;  opt(k).g70 = g70;
    opt(k).lg50 = lg50;  opt(k).lg70 = lg70;  opt(k).alpha = a50;
    opt(k).Qu = (2*pi/lg50) / (2 * a50);
    lines(end+1, :) = {o.key, 50, w50*1e3, g50*1e3, ee50, lg50*1e3, lg50/4*1e3, lg50/2*1e3, 8.686*a50/100}; %#ok<SAGROW>
    lines(end+1, :) = {o.key, 70.7, w70*1e3, g70*1e3, ee70, lg70*1e3, lg70/4*1e3, lg70/2*1e3, NaN}; %#ok<SAGROW>
end
TL = cell2table(lines, 'VariableNames', {'option', 'z0_ohm', 'width_mm', 'gap_mm', 'eff_er', ...
    'guided_wavelength_mm', 'len_90deg_mm', 'len_180deg_mm', 'loss_db_per_cm'});
writetable(TL, fullfile(repo, 'experiments', 'build-options-lines.csv'));
disp(TL);
fprintf('1.8 pF GJM15 self resonance with 0.4 nH: %.2f GHz\n', f_srf/1e9);

%% 2. Phase shifter
leak = 10^(-2*sw_iso_db/20);
a_sw = 10^(-sw_il_db/20);  g_sw = 10^(-sw_rl_db/20);
Ssw = zeros(2, 2, numel(f));  Ssw(1,1,:) = 1j*g_sw;  Ssw(2,2,:) = 1j*g_sw;  Ssw(2,1,:) = a_sw;  Ssw(1,2,:) = a_sw;
Zc = R_esr + 1 ./ (1j*2*pi*f*C_dc) + 1j*2*pi*f*L_esl;
targets = [0 90 180 270];
psrows = {};  psum = struct();
for k = 1:3
    o = opt(k);
    P.sw = s2abcd(Ssw, 50);  P.leak = leak;  P.f = f;  P.i0 = i0;  P.inb = inb;  P.L_feed = L_feed;
    P.ln = @(w, L) lineA(o, w, L, o.g50, f);
    P.w50 = o.w50;  P.d90 = o.lg50 / 4;  P.d180 = o.lg50 / 2;
    pad = P.ln(0.5e-3, 0.25e-3);                          % half an 0402 pad each side
    P.cap = casc(pad, serA(Zc), pad);
    % Two lines must leave pins 0.35 mm apart side by side: centres need
    % w50 + clearance (CPW: w50 + two gaps + a 0.2 mm ground finger).
    if strcmp(o.type, 'ms'), sep = o.w50 + o.clr; else, sep = o.w50 + 2*o.g50 + 0.2e-3; end
    Lfan = max(0.6e-3, sep - pin_pitch);                   % about a 27 deg flare
    n = 8;  ws = w_pin + (o.w50 - w_pin) * ((1:n) - 0.5) / n;
    P.fo = eye2(f);  for s = 1:n, P.fo = casc(P.fo, P.ln(ws(s), Lfan/n)); end
    P.fi = eye2(f);  for s = n:-1:1, P.fi = casc(P.fi, P.ln(ws(s), Lfan/n)); end
    best = [];  bestscore = inf;  fallback = [];  fbs = inf;
    for L_ref = (2:0.5:12) * 1e-3
        for L_mid = (2:0.5:16) * 1e-3
            [~, err, il, rl] = channel(P, L_ref, L_mid);
            ok = max(rl) <= -10 && max(abs(err)) <= 10 && max(il) - min(il) <= 1;
            if ok && max(il) < bestscore, bestscore = max(il); best = [L_ref L_mid]; end
            if max(rl) < fbs, fbs = max(rl); fallback = [L_ref L_mid]; end
        end
    end
    if isempty(best), best = fallback; end
    [ph, err, il, rl] = channel(P, best(1), best(2));
    for s = 1:4
        psrows(end+1, :) = {o.key, Lfan*1e3, best(1)*1e3, best(2)*1e3, s-1, targets(s), ph(s), err(s), ...
                            il(s), max(il) - min(il), max(rl)}; %#ok<SAGROW>
    end
    opt(k).Lfan = Lfan;  opt(k).ps = struct('err', max(abs(err)), 'ilmin', min(il), 'ilmax', max(il), ...
                                           'spread', max(il) - min(il), 'rl', max(rl), 'Lref', best(1), 'Lmid', best(2));
    fprintf('%s shifter: fan %.2f mm, ref %.1f joint %.1f mm: err %.1f deg, loss %.2f to %.2f dB, spread %.2f, S11 %.1f dB\n', ...
            o.key, Lfan*1e3, best*1e3, max(abs(err)), min(il), max(il), max(il) - min(il), max(rl));
    % S11 against frequency of the worst state, for the plot
    [~, ~, ~, ~, s11c] = channel(P, best(1), best(2));
    opt(k).s11c = s11c;
end
TP = cell2table(psrows, 'VariableNames', {'option', 'pin_taper_mm', 'L_ref_mm', 'L_mid_mm', 'state', 'target_deg', ...
    'phase_deg', 'error_deg', 'insertion_loss_db', 'loss_spread_db', 'worst_s11_in_band_db'});
writetable(TP, fullfile(repo, 'experiments', 'build-options-phase-shifter.csv'));

%% 3. Wilkinson tree, resistor where it can sit
wrows = {};
for k = 1:3
    o = opt(k);
    mk1 = @(w, L, g) mk(o, w, L, g);
    % arm end centres: one arm width plus clearance (CPW: one slot between the arms)
    if strcmp(o.type, 'ms'), s_c = o.w70 + o.clr; else, s_c = o.w70 + o.g70; end
    L_r = max(0.1e-3, abs(s_c - 1.0e-3) / 2);   % 0402 pads at 1.0 mm centres, trace from each arm end
    c = circuit(['comb' o.key]);
    wk(c, 1, 11, 12, mk1, o, L_r, 100);
    add(c, [11 21 0 0], mk1(o.w50, 20.96e-3, o.g50));
    add(c, [12 22 0 0], mk1(o.w50, 20.96e-3, o.g50));
    wk(c, 21, 2, 3, mk1, o, L_r, 200);
    wk(c, 22, 4, 5, mk1, o, L_r, 300);
    setports(c, [1 0], [2 0], [3 0], [4 0], [5 0]);
    sp = sparameters(c, f);
    thru = arrayfun(@(p) -20*log10(abs(sp.Parameters(1, p, i0))), 2:5);
    iso = inf;
    for a = 2:5, for b = a+1:5, iso = min(iso, -max(20*log10(abs(squeeze(rfparam(sp, a, b)))))); end, end
    dbi = @(x) max(20*log10(abs(x(inb))));
    rl_in  = max(arrayfun(@(p) dbi(squeeze(rfparam(sp, p, p))), 2:5));
    rl_out = dbi(squeeze(rfparam(sp, 1, 1)));
    opt(k).wk = struct('excess', mean(thru) - 10*log10(4), 'iso', iso, 'rl', max(rl_in, rl_out), 'Lr', L_r, 'sc', s_c);
    wrows(end+1, :) = {o.key, o.w70*1e3, o.g70*1e3, o.lg70/4*1e3, s_c*1e3, L_r*1e3, mean(thru) - 10*log10(4), ...
                       max(thru) - min(thru), iso, rl_in, rl_out}; %#ok<SAGROW>
end
TW = cell2table(wrows, 'VariableNames', {'option', 'arm_width_mm', 'arm_gap_mm', 'arm_length_mm', ...
    'arm_end_centres_mm', 'resistor_trace_mm', 'excess_loss_db', 'loss_spread_db', 'worst_isolation_db', ...
    'worst_input_s11_db', 'worst_output_s11_db'});
writetable(TW, fullfile(repo, 'experiments', 'build-options-wilkinson.csv'));
disp(TW(:, [1 5:11]));

%% 4. Filter: 3 resonators, 10 percent, 0.1 dB Chebyshev
ff = unique(round([linspace(1e9, 12e9, 2201) 2.44e9 5.8e9] / 1e6) * 1e6);
frows = {};  em_extra = 4.90 - 2.65;   % what the EM model added on the 1.6 mm design (bandpass-filter-em.csv)
for k = 1:3
    o = opt(k);  Qu = o.Qu;
    if strcmp(o.key, 'M4')       % filter referenced to L3, L2 cut away
        of = o;  of.h = h_m4_filter;  of.er = er_m4_filter;
        wf = fzero(@(w) z0of(of, w, 0) - 50, [0.06 15] * of.h);
        [ee, af] = eeff_of(of, wf, 0, f0);  Qu = (2*pi*sqrt(ee)/lam0) / (2*af);
    end
    S21 = ladder_s21(ff, f0, 0.10, 3, 0.1, Qu);
    il = -20*log10(abs(S21(ff == 5.8e9)));  rej = -20*log10(abs(S21(ff == 2.44e9))) - il;
    bn = trapz(ff, abs(S21).^2) / max(abs(S21))^2;
    if strcmp(o.type, 'ms')
        hf = o.h;  if strcmp(o.key, 'M4'), hf = h_m4_filter; end
        feat = 0.29e-3 * hf / 1.6e-3;  how = 'coupled line gap, 0.29 mm scaled by board height';
        il_phys = il;  rej_phys = rej;  S21p = S21;  caps = '';
    else
        [S21p, caps, feat] = cpw_filter(o, ff, f0);
        il_phys = -20*log10(abs(S21p(ff == 5.8e9)));  rej_phys = -20*log10(abs(S21p(ff == 2.44e9))) - il_phys;
        how = 'CPW gap (series gaps between resonators need EM to size)';
    end
    opt(k).flt = struct('Qu', Qu, 'il', il_phys, 'rej', rej_phys, 'bn', bn, 'feat', feat, 'S21', S21p);
    frows(end+1, :) = {o.key, Qu, il, rej, il_phys, rej_phys, il_phys + em_extra, bn/1e6, feat*1e3, how, caps}; %#ok<SAGROW>
end
TF = cell2table(frows, 'VariableNames', {'option', 'unloaded_q', 'ladder_il_db', 'ladder_rej_2440_db', ...
    'il_5800_db', 'rej_2440_db', 'il_with_em_extra_db', 'noise_bw_mhz', 'smallest_feature_mm', 'feature', 'coupling_caps'});
writetable(TF, fullfile(repo, 'experiments', 'build-options-filter.csv'));
disp(TF(:, 1:9));

%% 5. Range and saturation, one PMA3-83LN+ (board_candidates.m logic)
p_tx = 0;  g_tx = 2;  g_rx = 6;  g_array = 10*log10(4);  margin = 10;
det_top = -5;  det_floor = -60;  lna_g = 19.2;  lna_nf = 2.2;  conn_db = 0.6;
d = logspace(-1, 3, 2000);  fspl = 20*log10(4*pi*d/prm.lambda);
srows = {};  curves = zeros(3, numel(d));
for k = 1:3
    o = opt(k);
    board_db = o.ps.ilmax + o.wk.excess + conn_db;
    filt_db  = o.flt.il + em_extra;
    p_det = p_tx + g_tx + g_rx + g_array - fspl - board_db + lna_g - filt_db;
    n_th  = -174 + 10*log10(o.flt.bn) + board_db + lna_nf + lna_g - filt_db;
    fl = 10*log10(10^(det_floor/10) + 10^(n_th/10));
    u = p_det <= det_top & p_det >= fl + margin;
    curves(k, :) = p_det;
    rmin = min(d(u));  rmax = max(d(u));
    total = parts_usd + o.fab + strcmp(o.type, 'cpw') * 1;   % S: about $1 of 0402 ground jumpers and filter caps
    pass = {};
    chk = {'R3', o.ps.err <= 10; 'R5', o.ps.spread <= 1; 'R6', o.ps.rl <= -10; 'R7', board_db <= 5; ...
           'R9', o.wk.excess < 1 && o.wk.iso >= 20; 'R10', o.flt.rej >= 50; 'R11', o.flt.il <= 3; ...
           'R13', rmax >= 10; 'R14', rmin <= 1; 'R22', total <= 100};
    for q = 1:size(chk, 1), if chk{q, 2}, pass{end+1} = chk{q, 1}; end, end %#ok<SAGROW>
    fails = setdiff(chk(:, 1).', pass, 'stable');
    srows(end+1, :) = {o.name, o.w50*1e3, o.g50*1e3, o.w70*1e3, o.g70*1e3, o.ps.err, o.ps.spread, o.ps.rl, ...
        board_db, o.wk.iso, o.flt.il, filt_db, rmax, rmin, o.fab, total, o.flt.feat*1e3, ...
        strjoin(pass, ' '), strjoin(fails, ' ')}; %#ok<SAGROW>
end
TS = cell2table(srows, 'VariableNames', {'option', 'w50_mm', 'g50_mm', 'w707_mm', 'g707_mm', 'phase_err_deg', ...
    'loss_spread_db', 'worst_s11_db', 'board_loss_db', 'combiner_iso_db', 'filter_il_circuit_db', ...
    'filter_il_used_db', 'range_m', 'closest_m', 'fab_usd_est', 'total_usd', 'smallest_feature_mm', 'passes', 'fails'});
writetable(TS, fullfile(repo, 'experiments', 'build-options-summary.csv'));
disp(TS);

%% Plot
fig = figure('Color', 'w', 'Position', [100 100 1000 700]);
theme(fig, 'light');
tiledlayout(2, 2);
nexttile; bar(reshape(TP.insertion_loss_db, 4, []).'); xticklabels({opt.key}); grid on;
ylabel('loss per state (dB)'); legend('0', '90', '180', '270', 'Location', 'northwest'); title('Phase shifter loss');
nexttile; hold on; for k = 1:3, plot(f/1e9, opt(k).s11c, 'LineWidth', 1.4); end
xline(band/1e9, 'k:'); yline(-10, 'r--'); grid on; xlabel('GHz'); ylabel('worst state S11 (dB)');
legend({opt.key}, 'Location', 'south'); title('Phase shifter match');
nexttile; hold on; for k = 1:3, plot(ff/1e9, 20*log10(abs(opt(k).flt.S21)), 'LineWidth', 1.4); end
xlim([1 10]); ylim([-90 0]); grid on; xlabel('GHz'); ylabel('S21 (dB)'); legend({opt.key}, 'Location', 'south');
title('3 resonator 10% filter');
nexttile; semilogx(d, curves.', 'LineWidth', 1.4); hold on;
yline(det_top, 'k:'); yline(det_floor + margin, 'k:'); grid on; ylim([-90 30]);
xlabel('beacon distance (m)'); ylabel('detector power (dBm)'); legend({opt.key}, 'Location', 'southwest');
title('One PMA3-83LN+, 0 dBm beacon');
exportgraphics(fig, fullfile(repo, 'results', 'build_options.png'), 'Resolution', 200);

%% Functions
function t = mk(o, w, L, g)
if strcmp(o.type, 'ms')
    t = txlineMicrostrip('Width', w, 'Height', o.h, 'Thickness', o.t, 'EpsilonR', o.er, ...
                         'LossTangent', 0.02, 'SigmaCond', 5.8e7, 'LineLength', L);
else
    t = txlineCPW('ConductorWidth', w, 'SlotWidth', g, 'Height', o.h, 'Thickness', o.t, 'EpsilonR', o.er, ...
                  'LossTangent', 0.02, 'SigmaCond', 5.8e7, 'LineLength', L, 'ConductorBacked', false);
end
end

function z = z0of(o, w, g)
z = real(getZ0(mk(o, w, 1e-3, g), 5.8e9));
end

function [ee, a] = eeff_of(o, w, g, f0)
L = 10e-3;
sp = sparameters(mk(o, w, L, g), f0);  s21 = rfparam(sp, 2, 1);
b = -angle(s21) / L;  if b < 0, b = b + 2*pi/L; end
ee = (b * 299792458 / (2*pi*f0))^2;  a = -log(abs(s21)) / L;
end

function A = lineA(o, w, L, g, f)
global CACHE %#ok<GVMIS>
key = sprintf('%s_%.5f_%.6f_%.5f_%d_%.4f', o.key, w*1e3, L*1e3, g*1e3, numel(f), f(1)/1e9);
if ~isKey(CACHE, key)
    CACHE(key) = s2abcd(sparameters(mk(o, w, L, g), f).Parameters, 50);
end
A = CACHE(key);
end

function A = eye2(f)
A = repmat(eye(2), 1, 1, numel(f));
end

function A = serA(Z)
A = zeros(2, 2, numel(Z));  A(1,1,:) = 1;  A(2,2,:) = 1;  A(1,2,:) = Z;
end

function A = shuA(Y)
A = zeros(2, 2, numel(Y));  A(1,1,:) = 1;  A(2,2,:) = 1;  A(2,1,:) = Y;
end

function A = casc(varargin)
A = varargin{1};
for k = 2:nargin, A = pagemtimes(A, varargin{k}); end
end

function [ph, err, il, rl, s11c] = channel(P, L_ref, L_mid)
st = [0 0; 1 0; 0 1; 1 1];  dl = [P.d90 P.d180];
ph = zeros(4, 1);  err = ph;  il = ph;  rl = ph;  s11c = -inf(size(P.f));
for s = 1:4
    A2 = cell(1, 2);
    for k = 1:2
        path = @(L) casc(P.fo, P.cap, P.ln(P.w50, L), P.fi);
        Son  = abcd2s(casc(P.sw, path(L_ref + st(s, k)*dl(k)), P.sw), 50);
        Soff = abcd2s(path(L_ref + (1 - st(s, k))*dl(k)), 50);
        Son(2,1,:) = Son(2,1,:) + P.leak * Soff(2,1,:);  Son(1,2,:) = Son(2,1,:);
        A2{k} = s2abcd(Son, 50);
    end
    joint = casc(P.fo, P.cap, P.ln(P.w50, L_mid), P.fi);
    S = abcd2s(casc(P.cap, P.fi, A2{1}, joint, A2{2}, P.fo, P.cap, P.ln(P.w50, P.L_feed)), 50);
    s21 = squeeze(S(2,1,:));
    if s == 1, ref = s21(P.i0); end
    rel = mod(rad2deg(-angle(s21(P.i0) / ref)) + 1e-9, 360);
    if rel > 315, rel = rel - 360; end
    ph(s) = rel;  err(s) = rel - st(s, :) * [90; 180];
    il(s) = -20*log10(abs(s21(P.i0)));
    s11 = 20*log10(max(abs([squeeze(S(1,1,:)) squeeze(S(2,2,:))]), [], 2)).';
    rl(s) = max(s11(P.inb));
    s11c = max(s11c, s11);
end
end

function wk(c, n0, na, nb, mk1, o, L_r, base)
add(c, [n0 na 0 0], mk1(o.w70, o.lg70/4, o.g70));
add(c, [n0 nb 0 0], mk1(o.w70, o.lg70/4, o.g70));
add(c, [na base+1 0 0], mk1(0.3e-3, L_r, max(o.g70, 0.2e-3) * strcmp(o.type, 'cpw')));
add(c, [base+2 nb 0 0], mk1(0.3e-3, L_r, max(o.g70, 0.2e-3) * strcmp(o.type, 'cpw')));
add(c, [base+1 base+3], resistor(100));            % 0402 100 ohm
add(c, [base+3 base+2], inductor(0.3e-9));         % its body, about 0.3 nH
end

function [S21, caps, feat] = cpw_filter(o, ff, f0)
% Shorted quarter wave CPW stubs (ground is right beside them, no vias) coupled
% by series capacitors from J inverters. End caps are 0402 parts, the two inner
% couplings are small enough to be gaps in the centre strip. Stub lengths are
% then tuned for the best match in band.
w0 = 2*pi*f0;  Y0 = 1/50;  Yr = 1/50;  fbw = 0.10;
g = [1.0316 1.1474 1.0316];
b = pi/4 * Yr;
J01 = sqrt(Y0*b*fbw/g(1));  J12 = fbw*b/sqrt(g(1)*g(2));
Ce = J01 / (w0*sqrt(1 - (J01/Y0)^2));  Ci = J12 / w0;
L_esl = 0.4e-9;  Cn = Ce / (1 + w0^2*L_esl*Ce);        % part value that looks like Ce at 5.8 GHz
Cpart = max(0.1e-12, round(Cn*1e13)/1e13);             % GJM15 steps of 0.1 pF
fb = linspace(5.70e9, 5.90e9, 21);
% x = [end stub, middle stub (mm), inner gap capacitance (pF)]; the gaps are
% free to size, the end caps are fixed part values
resp = @(x, fr) stubfilt(o, fr, x(1:2) * 1e-3, Cpart, L_esl, x(3) * 1e-12);
cost = @(x) max(20*log10(abs(sub11(resp(x, fb)))));
lg = 299792458 / f0 / sqrt((o.er + 1)/2);
x = [0.22 0.22] * lg * 1e3;  x(3) = Ci * 1e12;
for r = 1:3, x = fminsearch(cost, x, optimset('TolX', 1e-5, 'MaxFunEvals', 800)); end
S = resp(x, ff);  S21 = squeeze(S(2,1,:)).';
caps = sprintf('ends %.1f pF 0402 (ideal %.3f), inner %.3f pF centre strip gaps (J inverter %.3f), stubs %.2f and %.2f mm, worst S11 %.1f dB', ...
               Cpart*1e12, Cn*1e12, x(3), Ci*1e12, x(1), x(2), cost(x));
fprintf('S filter: %s\n', caps);
feat = o.g50;
end

function s = sub11(S)
s = squeeze(S(1,1,:));
end

function S = stubfilt(o, fr, x, Cpart, L_esl, Ci)
w = 2*pi*fr;
Ze = 0.3 + 1./(1j*w*Cpart) + 1j*w*L_esl;  Zi = 1./(1j*w*Ci);
st = @(L) stubY(o, L, fr);
A = casc(serA(Ze), shuA(st(x(1))), serA(Zi), shuA(st(x(2))), serA(Zi), shuA(st(x(1))), serA(Ze));
S = abcd2s(A, 50);
end

function Y = stubY(o, L, fr)
A = s2abcd(sparameters(mk(o, o.w50, max(abs(L), 1e-4), o.g50), fr).Parameters, 50);
Y = squeeze(A(2,2,:) ./ A(1,2,:)).';     % shorted at the far end: Zin = B/D
end

function S21 = ladder_s21(f, f0, fbw, N, ripple_db, Qu)
% as in bandpass_filter.m
z0 = 50;  w0 = 2*pi*f0;  w = 2*pi*f(:).';
g  = cheby_g(N, ripple_db);
A = ones(size(w)); B = zeros(size(w)); C = zeros(size(w)); Dd = ones(size(w));
for k = 1:N
    if mod(k, 2) == 1
        L = g(k)*z0/(w0*fbw);  Cs = fbw/(w0*g(k)*z0);  R = w0*L/Qu;
        Z = R + 1j*w*L + 1./(1j*w*Cs);  a = 1; b = Z; c = 0; d = 1;
    else
        Cp = g(k)/(w0*fbw*z0);  Lp = fbw*z0/(w0*g(k));  G = w0*Cp/Qu;
        Y = G + 1j*w*Cp + 1./(1j*w*Lp);  a = 1; b = 0; c = Y; d = 1;
    end
    [A, B, C, Dd] = deal(A.*a + B.*c, A.*b + B.*d, C.*a + Dd.*c, C.*b + Dd.*d);
end
zl  = z0 * g(N+1);
S21 = 2*sqrt(z0/zl) ./ (A + B/zl + C*z0 + Dd*z0/zl);
S21 = reshape(S21, size(f));
end

function g = cheby_g(N, ripple_db)
bb = log(coth(ripple_db/17.37));  gam = sinh(bb/(2*N));
a  = sin((2*(1:N) - 1)*pi/(2*N));
b  = gam^2 + sin((1:N)*pi/N).^2;
g  = zeros(1, N+1);  g(1) = 2*a(1)/gam;
for k = 2:N, g(k) = 4*a(k-1)*a(k) / (b(k-1)*g(k-1)); end
if mod(N, 2) == 1, g(N+1) = 1; else, g(N+1) = coth(bb/4)^2; end
end
